"""Build the temple column and arch with Blender's bundled Python API.

Run from the repository: blender --background --factory-startup \
    --python-exit-code 1 --python tools/build_architecture.py
"""

from math import cos, pi, sin
from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets" / "models"
SOURCE = ROOT / "art_source" / "temple_architecture.blend"


def material(name, color, metallic=0.0):
    result = bpy.data.materials.new(name)
    result.use_nodes = True
    shader = result.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1.0)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = 0.78
    result.diffuse_color = (*color, 1.0)
    return result


def finish(obj, name, surface, bevel=0.015):
    obj.name = name
    obj.data.materials.append(surface)
    if bevel:
        modifier = obj.modifiers.new("Worn edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 2
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    return obj


def box(name, position, size, surface, bevel=0.015):
    bpy.ops.mesh.primitive_cube_add(size=1, location=position)
    obj = bpy.context.object
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(obj, name, surface, bevel)


def cylinder(name, height, radius, depth, surface):
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=radius, depth=depth, location=(0, 0, height))
    return finish(bpy.context.object, name, surface, 0.008)


def join_meshes(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return obj


def export(name):
    obj = join_meshes(name)
    bpy.ops.export_scene.gltf(
        filepath=str(OUTPUT / (name + ".glb")),
        export_format="GLB",
        use_selection=True,
        use_active_scene=True,
        export_yup=True,
        export_apply=True,
        export_cameras=False,
        export_lights=False,
    )
    obj.data.calc_loop_triangles()
    print(f"{name}: {len(obj.data.loop_triangles)} triangles")


bpy.ops.wm.read_factory_settings(use_empty=True)
OUTPUT.mkdir(parents=True, exist_ok=True)
SOURCE.parent.mkdir(parents=True, exist_ok=True)
stone = material("CarvedStone", (0.34, 0.35, 0.33))
bronze = material("AgedBronze", (0.27, 0.19, 0.1), metallic=0.55)
masonry = material("Masonry", (0.25, 0.27, 0.28))

column_scene = bpy.context.scene
column_scene.name = "Temple column"
box("Foundation", (0, 0, 0), (1.1, 1.1, 0.25), stone, 0.035)
box("Plinth", (0, 0, 0.22), (0.9, 0.9, 0.25), stone, 0.025)
box("Plinth lip", (0, 0, 0.37), (0.96, 0.96, 0.07), stone)
cylinder("Base torus", 0.46, 0.435, 0.1, stone)
cylinder("Base fillet", 0.56, 0.405, 0.09, bronze)

# A tapered, fluted shaft. The radial profile creates real grooves in the mesh.
levels = [(0.6, 0.365), (0.7, 0.38), (1.25, 0.37), (2.0, 0.35), (2.7, 0.33), (2.92, 0.345)]
vertices = []
faces = []
segments = 96
for height, radius in levels:
    for index in range(segments):
        angle = index * 2 * pi / segments
        groove = 0.026 * (0.5 + 0.5 * cos(angle * 12)) ** 2
        vertices.append(((radius - groove) * cos(angle), (radius - groove) * sin(angle), height))
for row in range(len(levels) - 1):
    for index in range(segments):
        following = (index + 1) % segments
        faces.append((row * segments + index, row * segments + following, (row + 1) * segments + following, (row + 1) * segments + index))
faces.extend([tuple(reversed(range(segments))), tuple((len(levels) - 1) * segments + i for i in range(segments))])
mesh = bpy.data.meshes.new("Fluted shaft")
mesh.from_pydata(vertices, [], faces)
mesh.update()
shaft = bpy.data.objects.new("Fluted shaft", mesh)
column_scene.collection.objects.link(shaft)
finish(shaft, "Fluted shaft", stone, bevel=0)
for polygon in mesh.polygons[:-2]:
    polygon.use_smooth = True

for height, radius, depth, surface in [
    (1.36, 0.372, 0.032, stone),
    (2.26, 0.348, 0.032, stone),
    (2.99, 0.41, 0.1, bronze),
    (3.09, 0.45, 0.1, stone),
]:
    cylinder("Shaft collar", height, radius, depth, surface)
box("Capital cushion", (0, 0, 3.19), (0.78, 0.78, 0.12), stone, 0.03)
box("Capital lower tier", (0, 0, 3.29), (0.92, 0.92, 0.1), stone, 0.025)
box("Capital crown", (0, 0, 3.39), (1, 1, 0.1), stone, 0.025)
for side in [-1, 1]:
    for axis in [0, 1]:
        position = [0.0, 0.0, 3.19]
        position[axis] = side * 0.39
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.1, location=position)
        finish(bpy.context.object, "Capital relief", bronze, bevel=0)
export("temple_column")

arch_scene = bpy.data.scenes.new("Sanctum arch")
bpy.context.window.scene = arch_scene
for side in [-1, 1]:
    box("Arch footing", (side * 3.08, 0, 0.18), (1.15, 1.1, 0.36), stone, 0.04)
    for row in range(4):
        box("Jamb stone", (side * 3.08, 0.325, (row + 0.5) * 2.97 / 4), (0.65, 0.65, 2.97 / 4 - 0.018), masonry, 0.022)
    box("Springing stone", (side * 3.08, 0.23, 2.94), (0.8, 0.88, 0.16), stone, 0.02)

for index in range(15):
    start = index * pi / 15 + 0.004
    end = (index + 1) * pi / 15 - 0.004
    points = []
    for depth in [0.0, 0.65]:
        for rx, ry, angle in [(2.75, 2.062, start), (3.41, 2.558, start), (3.41, 2.558, end), (2.75, 2.062, end)]:
            points.append((rx * cos(angle), depth, 2.97 + ry * sin(angle)))
    mesh = bpy.data.meshes.new("Arch wedge")
    mesh.from_pydata(points, [], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])
    mesh.update()
    obj = bpy.data.objects.new("Keystone" if index == 7 else "Voussoir", mesh)
    arch_scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    finish(obj, obj.name, stone if index % 3 == 1 else masonry, bevel=0.016)

# Raised keystone and bronze crest make the center legible from the game camera.
box("Keystone relief", (0, -0.06, 5.23), (0.35, 0.16, 0.49), stone, 0.035)
crest = box("Crest", (0, -0.155, 5.23), (0.13, 0.045, 0.13), bronze, 0.012)
crest.rotation_euler.y = pi / 4
export("sanctum_arch")

bpy.context.window.scene = column_scene
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE))
print(f"Source saved: {SOURCE}")
