import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

typedef _Point = ({double x, double y, double z});
typedef _Face = ({int a, int b, int c, int material, bool relief});
typedef _Surface = ({int color, double gloss, double reflection});

const _studio = <String, _Surface>{
  'Ink glass': (color: 0x15191f, gloss: 22, reflection: .71),
  'Lacquered black cap': (color: 0x272d36, gloss: 17, reflection: .67),
  'Chain and crest': (color: 0x464e59, gloss: 10, reflection: .76),
  'Platinum ink': (color: 0xaeb9c4, gloss: 8, reflection: .20),
  'Faceted cap studs': (color: 0x8cabc3, gloss: 11, reflection: .87),
};

class BottleMesh {
  BottleMesh._(this._vertices, this._faces, this._materials);

  final List<_Point> _vertices;
  final List<_Face> _faces;
  final List<_Surface> _materials;

  static Future<BottleMesh> load() async {
    final raw = jsonDecode(
      await rootBundle.loadString('assets/bottles/armaf_mesh.json'),
    ) as Map<String, dynamic>;
    final vertices = [
      for (final v in raw['vertices'] as List)
        (
          x: (v[0] as num).toDouble(),
          y: (v[1] as num).toDouble(),
          z: (v[2] as num).toDouble(),
        ),
    ];
    final materials = [
      for (final name in raw['materials'] as List) _studio[name]!,
    ];
    final faces = <_Face>[
      for (final f in raw['triangles'] as List)
        (a: f[0], b: f[1], c: f[2], material: f[3], relief: f[4] == 1),
    ];
    if (vertices.isEmpty ||
        faces.isEmpty ||
        vertices.any((v) => !v.x.isFinite || !v.y.isFinite || !v.z.isFinite) ||
        faces.any(
          (f) =>
              [f.a, f.b, f.c].any((i) => i < 0 || i >= vertices.length) ||
              f.material < 0 ||
              f.material >= materials.length,
        )) {
      throw const FormatException('Malha do frasco inválida.');
    }
    return BottleMesh._(vertices, faces, materials);
  }

  static Future<BottleMesh>? _armaf;
  static Future<BottleMesh> armaf() => _armaf ??= load();
}

/// Perspective projection of the evaluated Blender mesh, with a fixed light
/// rig, back-face culling and depth-sorted opaque triangles. No image frames.
class BottlePainter extends CustomPainter {
  const BottlePainter(this.mesh, this.yaw, this.pitch);

  final BottleMesh mesh;
  final double yaw, pitch;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = math.cos(pitch), sx = math.sin(pitch);
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final scale = math.min(size.height / 3.75, size.width / 3.3);
    const distance = 9.0;
    final points = <_Point>[];
    final projected = <Offset>[];
    for (final v in mesh._vertices) {
      final x = cy * v.x + sy * v.z;
      final z = cy * v.z - sy * v.x;
      final y = cx * v.y - sx * z;
      final depth = cx * z + sx * v.y;
      final s = scale * distance / (distance - depth);
      points.add((x: x, y: y, z: depth));
      projected.add(Offset(size.width / 2 + x * s, size.height / 2 - y * s));
    }

    final visible = <({_Face face, double depth, _Point normal})>[];
    for (final face in mesh._faces) {
      if (face.relief && cy * cx < .035) continue;
      final a = points[face.a], b = points[face.b], c = points[face.c];
      final ux = b.x - a.x, uy = b.y - a.y, uz = b.z - a.z;
      final vx = c.x - a.x, vy = c.y - a.y, vz = c.z - a.z;
      final nx = uy * vz - uz * vy;
      final ny = uz * vx - ux * vz;
      final nz = ux * vy - uy * vx;
      final depth = (a.z + b.z + c.z) / 3;
      if (nz * (distance - depth) - nx * a.x - ny * a.y <= 0) continue;
      final length = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (length < 1e-10) continue;
      visible.add((
        face: face,
        depth: depth,
        normal: (x: nx / length, y: ny / length, z: nz / length),
      ));
    }
    visible.sort((a, b) {
      if (a.face.relief != b.face.relief) return a.face.relief ? 1 : -1;
      return a.depth.compareTo(b.depth);
    });
    if (visible.isEmpty) return;

    final xy = Float32List(visible.length * 6);
    final colors = Int32List(visible.length * 3);
    var i = 0;
    for (final item in visible) {
      final f = item.face;
      final surface = mesh._materials[f.material];
      for (final index in [f.a, f.b, f.c]) {
        final p = projected[index];
        xy[i * 2] = p.dx;
        xy[i * 2 + 1] = p.dy;
        colors[i++] = _reflect(surface, item.normal, points[index]);
      }
    }
    final triangles = ui.Vertices.raw(
      ui.VertexMode.triangles,
      xy,
      colors: colors,
    );
    canvas.drawVertices(triangles, BlendMode.dst, Paint());
  }

  int _reflect(_Surface surface, _Point n, _Point p) {
    final (x: x, y: y, z: z) = n;
    final diffuse = .67 + .46 * math.max(0, -.55 * x + .71 * y + .44 * z);
    final key = math.pow(
      math.max(0, -.39 * x + .47 * y + .79 * z),
      surface.gloss,
    );
    final strip = math.pow(
      math.max(0, .71 * x + .15 * y + .68 * z),
      surface.gloss * .66,
    );
    final rim = math.pow(1 - z.clamp(0, 1), 4) * .27;
    final left = (.5 - p.x * .34 + p.y * .21).clamp(.05, 1);
    final right = (.4 + p.x * .52 + p.y * .15).clamp(.05, 1);
    final specular =
        surface.reflection * (.69 * key * left + .68 * strip * right + rim);
    int channel(int base, double tint) =>
        (base * diffuse + 255 * tint * specular).round().clamp(0, 255);
    final r = channel(surface.color >> 16, .86);
    final g = channel(surface.color >> 8 & 255, .95);
    final b = channel(surface.color & 255, 1);
    return 0xff000000 | r << 16 | g << 8 | b;
  }

  @override
  bool shouldRepaint(BottlePainter oldDelegate) =>
      mesh != oldDelegate.mesh ||
      yaw != oldDelegate.yaw ||
      pitch != oldDelegate.pitch;
}
