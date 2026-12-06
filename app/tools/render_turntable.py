"""Render the Armaf showcase turntable. Run with Blender, e.g.
blender -b --python tools/render_turntable.py -- /path/to/frames
Source frame 00 is a frontal view. Pack the resulting frames with pack_turntable.py.
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
from render_bottles import build, box, disc, label, material, point_at

out = Path(sys.argv[sys.argv.index("--") + 1])
out.mkdir(parents=True, exist_ok=True)
scene, camera = build("armaf")
mat = bpy.data.materials
glass = mat["Ink glass"].node_tree.nodes.get("Principled BSDF")
glass.inputs["Base Color"].default_value = (.020, .019, .018, 1)
glass.inputs["Roughness"].default_value = .18
glass.inputs["Metallic"].default_value = .20
glass.inputs["Coat Weight"].default_value = .42
glass.inputs["Coat Roughness"].default_value = .12
cap = mat["Lacquered black cap"].node_tree.nodes.get("Principled BSDF")
cap.inputs["Roughness"].default_value = .2
cap.inputs["Coat Weight"].default_value = .31
polished = material("Smoked polished metal", (.12,.11,.095), .20, .79)
box("Thin seat under the cap", .012, .008, 2.337, .65, .60, .064, polished, .026)
disc("Hairline medallion bevel", -.015, -.537, 1.52, .203, .010, polished, True, .004)
disc("Recessed dial face", -.015, -.545, 1.52, .184, .014,
    mat["Lacquered black cap"], True, .006)
bpy.data.objects["ARMAF"].location.y = -.554
label("EAU DE PARFUM", 0, -.461, .31, .052, mat["Platinum ink"], spacing=1.09)
for ix in range(3):
    for iz in range(2):
        disc("Stud bezel", -.215 + ix * .215, -.401, 2.545 + iz * .17,
            .048, .014, polished, True, .004)
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.76,.67,.55,1)
bpy.data.lights["Cool side strip"].color = (1,.86,.70)
bpy.data.lights["Cool side strip"].energy = 285
bpy.data.lights["Cool side strip"].size = .62
bpy.data.lights["Large key"].energy = 480
bpy.data.lights["Front bounce"].energy = 46
camera.location = (0, -6.0, 2.24)
point_at(camera, (0, 0, 1.44))
camera.data.ortho_scale = 3.39
scene.render.resolution_x = 300
scene.render.resolution_y = 352
scene.cycles.samples = 20
scene.cycles.use_denoising = True
scene.render.image_settings.compression = 12

def enable_gpu():
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for backend in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = backend
            prefs.refresh_devices()
            gpu = [d for d in prefs.devices if d.type == backend]
            if not gpu:
                continue
            for device in prefs.devices:
                device.use = device.type == backend
            scene.cycles.device = "GPU"
            return
        except (TypeError, RuntimeError):
            continue

enable_gpu()
bpy.context.view_layer.update()
objects = [(obj, obj.matrix_world.copy()) for obj in scene.objects if obj.type in ("MESH","FONT")]
args = sys.argv[sys.argv.index("--")+2:]
indices = range(60) if not args else [int(arg) for arg in args]
for i in indices:
    turn = Matrix.Rotation(i * math.tau / 60, 4, "Z")
    for obj, initial in objects:
        obj.matrix_world = turn @ initial
    scene.render.filepath = str(out / f"watch-{i:02}.png")
    bpy.ops.render.render(write_still=True)
