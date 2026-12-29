"""Build the city's reusable Blender models.

blender --background --factory-startup --python-exit-code 1 --python tools/build_city.py
"""

from math import atan2, cos, pi, sin
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets" / "models" / "city"
OUTPUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)


def surface(name, color, metal=0.0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = 0.82
    shader.inputs["Metallic"].default_value = metal
    return mat


stone = surface("CityStone", (0.64, 0.59, 0.48))
plaster = surface("WarmPlaster", (0.77, 0.64, 0.44))
wood = surface("DarkTimber", (0.16, 0.105, 0.065))
roof = surface("BlueSlate", (0.12, 0.2, 0.29))
glass = surface("WindowGlow", (0.58, 0.48, 0.25))
iron = surface("Iron", (0.13, 0.14, 0.13), 0.5)
red = surface("CanvasRed", (0.52, 0.16, 0.1))
cream = surface("CanvasCream", (0.84, 0.74, 0.5))
leaves = surface("Leaves", (0.18, 0.3, 0.12))
produce = surface("Produce", (0.65, 0.34, 0.12))


def cube(name, location, size, mat, bevel=0.025):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    if bevel:
        mod = obj.modifiers.new("Soft edges", "BEVEL")
        mod.width = bevel
        mod.segments = 1
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


def cylinder(name, location, radius, height, mat, vertices=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=height, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def geometry(name, vertices, faces, mat):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def new_scene(name):
    scene = bpy.data.scenes.new(name)
    bpy.context.window.scene = scene


def save_asset(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / (name + ".glb")), export_format="GLB",
                              use_selection=True, use_active_scene=True, export_yup=True,
                              export_cameras=False, export_lights=False)
    print("CITY_ASSET:", name)


def window(x, z, width=0.9, y=-2.03):
    cube("Window recess", (x, y, z), (width + 0.18, 0.1, 1.35), wood)
    cube("WindowGlow", (x, y - 0.065, z), (width, 0.04, 1.14), glass, 0)
    cube("Mullion", (x, y - 0.1, z), (0.065, 0.055, 1.2), wood, 0)
    cube("Transom", (x, y - 0.1, z), (width, 0.055, 0.055), wood, 0)
    cube("Sill", (x, y - 0.1, z - 0.7), (width + 0.3, 0.3, 0.12), stone)


for variant, height in [("townhouse", 4.6), ("cottage", 3.4), ("inn", 5.6)]:
    new_scene(variant)
    cube("Foundation", (0, 0, 0.3), (5.2, 4.4, 0.6), stone)
    cube("Plaster", (0, 0, height / 2 + 0.3), (5, 4, height), plaster)
    for level in [0.6, height * 0.52, height + 0.3]:
        cube("Front beam", (0, -2.04, level), (5.1, 0.13, 0.17), wood)
        cube("Back beam", (0, 2.04, level), (5.1, 0.13, 0.17), wood)
    for x in [-2.45, -0.85, 0.85, 2.45]:
        cube("Upright", (x, -2.05, height / 2 + 0.3), (0.13, 0.15, height), wood)
    for x in [-2.48, 2.48]:
        for y in [-2, 2]:
            cube("Corner timber", (x, y, height / 2 + 0.3), (0.2, 0.2, height), wood)
    cube("Door", (0, -2.1, 1.05), (1.13, 0.16, 2.1), wood)
    cube("Door lintel", (0, -2.16, 2.18), (1.4, 0.25, 0.17), stone)
    for x in [-1.65, 1.65]:
        window(x, 1.6)
        if height > 4: window(x, height - 0.6)
    if variant == "inn": window(0, height - 0.6)
    # Gable and two sloped roofs, with tile courses visible from the game camera.
    eave = height + 0.4
    ridge = eave + 1.65
    geometry("Gable", [(-2.5,-2,eave),(2.5,-2,eave),(0,-2,ridge),(-2.5,2,eave),(2.5,2,eave),(0,2,ridge)],
             [(0,2,1),(3,4,5),(0,1,4,3),(0,3,5,2),(1,2,5,4)], plaster)
    slope = atan2(1.65, 2.8)
    for side in [-1, 1]:
        panel = cube("Slate roof", (side * 1.4, 0, eave + 0.825), (3.28, 4.7, 0.12), roof)
        panel.rotation_euler.y = side * slope
        for row in range(9):
            x = side * (0.16 + row * 0.31)
            z = ridge - abs(x) * 1.65 / 2.8 + 0.11
            strip = cube("Tile course", (x, 0, z), (0.035, 4.72, 0.045), roof, 0)
            strip.rotation_euler.y = side * slope
    cube("Ridge cap", (0, 0, ridge + 0.06), (0.18, 4.8, 0.16), roof)
    cube("Chimney", (1.55, 0.9, ridge - 0.2), (0.55, 0.6, 1.65), stone)
    cube("Chimney cap", (1.55, 0.9, ridge + 0.65), (0.7, 0.75, 0.15), stone)
    save_asset(variant)

new_scene("market_stall")
for x in [-1.2, 1.2]:
    for y in [-0.75, 0.75]: cube("Post", (x, y, 1.2), (0.1, 0.1, 2.4), wood)
cube("Counter", (0, 0, 0.8), (2.6, 1.6, 0.2), wood)
for index in range(8):
    awning = cube("Striped awning", (-1.4 + index * 0.4, 0, 2.5), (0.4, 2.25, 0.08), red if index % 2 else cream, 0)
    awning.rotation_euler.x = 0.13
    cube("Valance", (-1.4 + index * 0.4, -1.1, 2.2), (0.4, 0.04, 0.35), red if index % 2 else cream, 0)
for x in [-0.8, 0, 0.8]:
    cube("Produce crate", (x, 0, 1), (0.65, 0.8, 0.3), wood)
    for y in [-0.2, 0.1]:
        for dx in [-0.15, 0.15]:
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=0.15,location=(x+dx,y,1.22))
            bpy.context.object.data.materials.append(produce)
save_asset("market_stall")

new_scene("cypress")
cylinder("Trunk", (0,0,1.3),0.16,2.6,wood)
for z,r in [(2,0.9),(2.9,0.8),(3.7,0.6),(4.3,0.35)]:
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=1,location=(0,0,z))
    obj=bpy.context.object;obj.scale=(r,r,1.05);obj.data.materials.append(leaves)
cylinder("Planter",(0,0,0.26),0.65,0.52,stone)
save_asset("cypress")

new_scene("street_lamp")
cylinder("Base",(0,0,0.15),0.23,0.3,iron)
cylinder("Post",(0,0,1.65),0.065,3.1,iron)
cube("Lamp arm",(0.24,0,3.12),(0.6,0.08,0.08),iron)
cube("Lantern glass",(0.48,0,2.94),(0.3,0.3,0.5),glass)
for x in [0.31,0.65]:
    for y in [-0.17,0.17]:cube("Lantern frame",(x,y,2.94),(0.035,0.035,0.6),iron,0)
cube("Lantern lid",(0.48,0,3.27),(0.46,0.46,0.1),iron)
cube("Lantern foot",(0.48,0,2.62),(0.42,0.42,0.08),iron)
save_asset("street_lamp")

new_scene("city_fountain")
for z,r,h in [(0.15,2.2,0.3),(0.38,1.95,0.16),(0.63,0.4,0.9),(1.18,0.9,0.15),(1.58,0.17,0.8),(2.0,0.46,0.15)]:
    cylinder("Fountain stone",(0,0,z),r,h,stone,32)
bpy.ops.mesh.primitive_torus_add(major_radius=1.98,minor_radius=0.14,major_segments=48,minor_segments=8,location=(0,0,0.49))
bpy.context.object.data.materials.append(stone)
save_asset("city_fountain")

new_scene("cathedral")
cube("Nave",(0,2.5,4.8),(13,7,9.6),stone)
cube("Facade base",(0,-1.12,0.35),(14,0.6,0.7),stone)
for x in [-5.6,5.6]:
    cube("Bell tower",(x,-0.1,6.6),(2.5,3.2,13.2),stone)
    for z in [3.2,6.4,9.6,12.7]:cube("Tower molding",(x,-0.1,z),(2.8,3.5,0.18),stone)
    bpy.ops.mesh.primitive_cone_add(vertices=4,radius1=2.15,depth=3.4,location=(x,-0.1,14.9),rotation=(0,0,pi/4))
    bpy.context.object.data.materials.append(roof)
for x in [-3.3,3.3]:
    for z in [3,6.4]:window(x,z,width=1.05,y=-1.06)
cube("Main doors",(0,-1.17,2),(2.5,0.18,4),wood)
for x in [-1.42,1.42]:cube("Portal jamb",(x,-1.35,2.3),(0.3,0.6,4.6),stone)
cube("Portal lintel",(0,-1.4,4.65),(3.15,0.7,0.35),stone)
for x in [-0.85,-0.3,0.3,0.85]:
    for z in [0.8,1.8,2.8,3.7]:cube("Door panel",(x,-1.29,z),(0.42,0.09,0.65),iron)
bpy.ops.mesh.primitive_torus_add(major_radius=1.12,minor_radius=0.13,major_segments=32,minor_segments=8,location=(0,-1.21,6.7),rotation=(pi/2,0,0))
bpy.context.object.data.materials.append(stone)
window(0,6.7,width=1.4,y=-1.1)
for x in [-4.1,-2.3,2.3,4.1]:cube("Facade buttress",(x,-1.2,4.3),(0.22,0.5,8.6),stone)
save_asset("cathedral")

bpy.data.scenes.remove(bpy.data.scenes.get("Scene"))
bpy.context.window.scene=bpy.data.scenes.get("townhouse")
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "art_source" / "city.blend"))
