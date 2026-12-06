"""Rebuild the preview's three bottle studies and their transparent renders."""

import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets" / "bottles"
OUTPUT.mkdir(parents=True, exist_ok=True)
ARGS = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
SCENES = ("armaf", "terre", "aventus")
ANGLES = (-25, 0, 27)


def material(name, color, rough=.3, metal=0, glass=0, coat=.18):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Transmission Weight"].default_value = glass
    shader.inputs["Coat Weight"].default_value = coat
    shader.inputs["IOR"].default_value = 1.46
    mat.diffuse_color = (*color, 1)
    return mat


def finish(obj, name, mat, radius=0):
    obj.name = name
    obj.data.materials.append(mat)
    if radius:
        bevel = obj.modifiers.new("Rounded manufacturing edges", "BEVEL")
        bevel.width = radius
        bevel.segments = 4
        bevel.harden_normals = True
        obj.modifiers.new("Face normals", "WEIGHTED_NORMAL")
    return obj


def box(name, x, y, z, w, d, h, mat, radius=.035):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z))
    obj = bpy.context.object
    obj.dimensions = (w, d, h)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(obj, name, mat, radius)


def disc(name, x, y, z, radius, depth, mat, vertical=False, bevel=.015):
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=radius, depth=depth,
                                      location=(x, y, z))
    obj = bpy.context.object
    if vertical:
        obj.rotation_euler.x = math.pi / 2
    for face in obj.data.polygons:
        face.use_smooth = len(face.vertices) == 4
    return finish(obj, name, mat, bevel)


def label(text, x, y, z, size, mat, font=None, spacing=1):
    data = bpy.data.curves.new(text, "FONT")
    data.body = text
    data.align_x = "CENTER"
    data.align_y = "CENTER"
    data.size = size
    data.space_character = spacing
    if font:
        data.font = font
    obj = bpy.data.objects.new(text, data)
    bpy.context.collection.objects.link(obj)
    obj.location = (x, y, z)
    obj.rotation_euler.x = math.pi / 2
    return finish(obj, text, mat)


def arm():
    black = material("Ink glass", (.023, .025, .030), .2, .28)
    cap = material("Lacquered black cap", (.038, .042, .049), .25, .48)
    dark = material("Chain and crest", (.052, .057, .065), .29, .72)
    ink = material("Platinum ink", (.59, .63, .67), .36, .34)
    crystal = material("Faceted cap studs", (.65, .76, .86), .15, .55)
    box("Black glass body", 0, 0, 1.16, 1.88, .91, 2.32, black, .079)
    box("Black square cap", .012, .008, 2.63, .88, .8, .63, cap, .051)
    for ix in range(3):
        for iz in range(2):
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=.043,
                location=(-.215 + ix * .215, -.397, 2.545 + iz * .17))
            finish(bpy.context.object, "Cut crystal", crystal)
    for i in range(15):
        t = i / 14
        x = -.51 + .49 * t
        y = -.472
        z = 2.24 - .57 * t + .12 * math.sin(math.pi * t)
        bpy.ops.mesh.primitive_torus_add(major_segments=16, minor_segments=8,
             major_radius=.038, minor_radius=.008, location=(x, y, z),
             rotation=(math.pi / 2, t, (-1)**i * .65))
        finish(bpy.context.object, "Medallion chain link", dark)
    disc("Medallion rim", -.015, -.487, 1.52, .23, .065, dark, True)
    disc("Medallion face", -.015, -.526, 1.52, .193, .019, cap, True)
    label("ARMAF", -.015, -.537, 1.52, .074, ink, spacing=1.04)
    label("club de nuit", 0, -.461, .69, .19, ink)
    label("INTENSE MAN", 0, -.461, .48, .091, ink, spacing=1.2)


def terre(serif):
    gold = material("Cognac-colored fragrance", (.65, .28, .072), .19, .0, .45)
    glass = material("Clear tinted edges", (.93, .71, .45), .13, 0, .85)
    orange = material("Orange molded base", (.62, .105, .02), .25, .22)
    metal = material("Brushed shoulders", (.62, .66, .72), .22, .89)
    black = material("Black spray cover", (.017, .019, .025), .25, .38)
    ink = material("Deep warm lettering", (.038, .017, .012), .45)
    box("Glass bottle", 0, 0, 1.28, 1.58, .77, 2.40, glass, .09)
    box("Perfume fill and meniscus", 0, 0, 1.23, 1.43, .64, 2.04, gold, .057)
    for x in (-.58, .58):
        box("Orange H base rail", x, 0, .073, .33, .71, .146, orange, .04)
    box("Orange H crossbar", 0, 0, .067, .88, .23, .133, orange, .015)
    box("Reflective shoulder", 0, 0, 2.45, 1.58, .77, .23, metal, .067)
    disc("Sliding black cap", 0, 0, 2.76, .353, .51, black, bevel=.04)
    disc("Circular cap insert", 0, 0, 3.018, .205, .012, black)
    label("TERRE", 0, -.392, 1.66, .24, ink, serif, 1.12)
    label("D’HERMÈS", 0, -.392, 1.42, .153, ink, serif, 1.13)
    label("HERMÈS", 0, -.392, .39, .095, ink, serif)
    label("PARIS", 0, -.392, .31, .06, ink)


def aventus(serif):
    glass = material("Pale champagne glass", (.83, .77, .56), .14, 0, .8)
    core = material("Clear fragrance fill", (.75, .58, .27), .19, 0, .56)
    black = material("Textured black wrap", (.028, .03, .038), .34, .18)
    cap = material("Ebony cap", (.026, .027, .031), .26, .44)
    foil = material("Silver foiled lettering", (.7, .74, .79), .26, .62)
    nozzle = material("Collar chrome", (.63, .67, .72), .19, .85)
    box("Rounded flacon", 0, 0, 1.125, 1.84, .82, 2.25, glass, .22)
    box("Liquid", 0, 0, 1.15, 1.65, .65, 1.90, core, .18)
    box("Black lower wrap", 0, 0, .81, 1.857, .83, 1.50, black, .17)
    box("Silver upper label field", 0, -.421, 1.211, 1.508, .027, .49, foil, .022)
    label("AVENTUS", 0, -.44, 1.205, .185, black, serif, 1.14)
    label("CREED", 0, -.422, .66, .185, foil, serif, 1.12)
    label("EAU DE PARFUM", 0, -.422, .396, .077, foil, spacing=1.11)
    disc("Sprayer collar", 0, 0, 2.25, .34, .21, nozzle)
    disc("Lower cap", 0, 0, 2.459, .423, .285, cap, bevel=.047)
    disc("Upper cap", 0, 0, 2.685, .366, .235, cap, bevel=.045)
    label("CREED", 0, -.423, 2.48, .089, foil, serif)


def point_at(item, position):
    item.rotation_euler = (Vector(position) - item.location).to_track_quat("-Z", "Y").to_euler()


def area(name, position, power, rgb, width, height):
    light = bpy.data.lights.new(name, "AREA")
    light.energy, light.color = power, rgb
    light.shape, light.size, light.size_y = "RECTANGLE", width, height
    source = bpy.data.objects.new(name, light)
    bpy.context.collection.objects.link(source)
    source.location = position
    point_at(source, (0, 0, 1.4))


def build(which):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.name = f"{which.title()} · product study"
    font = bpy.data.fonts.load(str(ROOT / "assets" / "fonts" / "fraunces.ttf"))
    if which == "armaf":
        arm()
    elif which == "terre":
        terre(font)
    else:
        aventus(font)
    world = bpy.data.worlds.new("Neutral studio")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (.61, .68, .75, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = .37
    scene.world = world
    area("Large key", (-3.1, -3.4, 5.3), 390, (1, .9, .8), 3.3, 4)
    area("Cool side strip", (2.6, -.95, 3.0), 245, (.66, .82, 1), 1.15, 4)
    area("Back light through the glass", (1.3, 2.4, 4), 390, (1, .78, .54), 2.3, 3.4)
    area("Front bounce", (0, -4, 1.8), 32, (.8, .88, 1), 2, 2.8)
    camera = bpy.data.objects.new("Inspection camera", bpy.data.cameras.new("Product orthographic"))
    bpy.context.collection.objects.link(camera)
    scene.camera = camera
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 3.54
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 18
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 7
    scene.cycles.transmission_bounces = 5
    scene.render.resolution_x = 340
    scene.render.resolution_y = 400
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    return scene, camera


def export_armaf():
    """Export the evaluated Blender study for Acorde's opaque mesh renderer."""
    build("armaf")
    graph = bpy.context.evaluated_depsgraph_get()
    vertices, triangles, materials = [], [], []
    for obj in bpy.context.scene.objects:
        if obj.type not in {"MESH", "FONT"}:
            continue
        evaluated = obj.evaluated_get(graph)
        mesh = evaluated.to_mesh()
        mesh.calc_loop_triangles()
        offset = len(vertices)
        # Blender Z-up to the viewer's Y-up, +Z facing the camera.
        for vertex in mesh.vertices:
            x, y, z = obj.matrix_world @ vertex.co
            vertices.append([round(x, 5), round(z - 1.47, 5), round(-y, 5)])
        name = obj.data.materials[0].name
        if name not in materials:
            materials.append(name)
        for face in mesh.loop_triangles:
            # Relief on the front plane is composited over the opaque shell.
            # Triangle-depth averages alone can hide this shallow lettering.
            front = obj.name not in {"Black glass body", "Black square cap"}
            triangles.append([*(i + offset for i in face.vertices), materials.index(name), int(front)])
        evaluated.to_mesh_clear()
    (OUTPUT / "armaf_mesh.json").write_text(
        json.dumps({"vertices": vertices, "triangles": triangles, "materials": materials},
                   separators=(",", ":")), encoding="utf-8"
    )


if __name__ == "__main__":
    if "mesh" in ARGS:
        export_armaf()
    else:
        for product in SCENES:
            if ARGS and product not in ARGS:
                continue
            scene, camera = build(product)
            for index, degrees in enumerate(ANGLES):
                angle = math.radians(degrees)
                camera.location = (5 * math.sin(angle), -5 * math.cos(angle), 2.36)
                point_at(camera, (0, 0, 1.635))
                scene.render.filepath = str(OUTPUT / f"{product}_{index}.png")
                bpy.ops.render.render(write_still=True)
