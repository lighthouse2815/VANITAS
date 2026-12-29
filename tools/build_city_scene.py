"""Write the editable city scene using the models exported by build_city.py."""

from pathlib import Path
from math import atan2, ceil, degrees, hypot
import re
import json

ROOT = Path(__file__).resolve().parents[1]
resources = []
nodes = []


def external(kind, path, identity):
    resources.append(f'[ext_resource type="{kind}" path="res://{path}" id="{identity}"]\n')


def resource(kind, identity, properties):
    resources.append(f'[sub_resource type="{kind}" id="{identity}"]\n{properties}\n')


def node(name, kind, parent=".", properties="", instance=None):
    declaration = f'[node name="{name}"'
    if kind:
        declaration += f' type="{kind}"'
    if parent is not None:
        declaration += f' parent="{parent}"'
    if instance:
        declaration += f' instance=ExtResource("{instance}")'
    nodes.append(declaration + "]\n" + properties + "\n")


def box(name, position, size, material="paving", parent=".", collision=False):
    material_ref = f'ExtResource("{material}_material")' if material in {"paving", "stone", "road", "plaza"} else f'SubResource("{material}")'
    node(name, "CSGBox3D", parent,
         f'position = Vector3({position})\nsize = Vector3({size})\nuse_collision = {str(collision).lower()}\nmaterial = {material_ref}\n')


def model(name, identity, x, z, rotation=0, collision=None, y=0, collision_z=0):
    node(name, "Node3D", ".", f'position = Vector3({x}, {y}, {z})\nrotation_degrees = Vector3(0, {rotation}, 0)\n')
    node("Model", None, name, instance=identity)
    if collision:
        width, height, depth = collision
        shape = re.sub(r"[^a-zA-Z0-9_]", "_", name) + "_shape"
        resource("BoxShape3D", shape, f'size = Vector3({width}, {height}, {depth})\n')
        node("Body", "StaticBody3D", name)
        node("Shape", "CollisionShape3D", name + "/Body", f'position = Vector3(0, {height / 2}, {collision_z})\nshape = SubResource("{shape}")\n')


def balustrade(name, x, z, length, y=0, along_x=True):
    count = max(1, ceil(length / 2))
    segment = length / count
    for index in range(count):
        offset = (index + 0.5) * segment - length * 0.5
        px, pz = (x + offset, z) if along_x else (x, z + offset)
        node(name + "Segment" + str(index), None, ".",
             f'position = Vector3({px}, {y}, {pz})\nrotation_degrees = Vector3(0, {0 if along_x else 90}, 0)\nscale = Vector3({segment / 2}, 1, 1)\n', "terrace_rail")
    width, depth = (length + 0.35, 0.4) if along_x else (0.4, length + 0.35)
    shape = re.sub(r"[^a-zA-Z0-9_]", "_", name) + "_barrier"
    resource("BoxShape3D", shape, f'size = Vector3({width}, 1.2, {depth})\n')
    node(name + "Body", "StaticBody3D", ".", f'position = Vector3({x}, {y + 0.6}, {z})\n')
    node("Shape", "CollisionShape3D", name + "Body", f'shape = SubResource("{shape}")\n')


def bridge(name, x, z):
    model(name, "canal_bridge", x, z)
    node("Body", "StaticBody3D", name)
    for index in range(14):
        z0 = -3.5 + index * 0.5
        z1 = z0 + 0.5
        h0 = 0.04 + 1.05 * (1 - (z0 / 3.5) ** 2)
        h1 = 0.04 + 1.05 * (1 - (z1 / 3.5) ** 2)
        points = [
            (side * 3.5, height - inset, depth)
            for side in (-1, 1)
            for depth, height in ((z0, h0), (z1, h1))
            for inset in (0.0, 0.24)
        ]
        coordinates = ", ".join(f"{value:.6f}" for point in points for value in point)
        shape = name + "_deck_" + str(index)
        resource("ConvexPolygonShape3D", shape, f'points = PackedVector3Array({coordinates})\n')
        node("Deck" + str(index), "CollisionShape3D", name + "/Body", f'shape = SubResource("{shape}")\n')
        rail_shape = name + "_rail_" + str(index)
        resource("BoxShape3D", rail_shape, 'size = Vector3(0.42, 1.3, 0.52)\n')
        for side in (-1, 1):
            node(f"Rail{side}_{index}", "CollisionShape3D", name + "/Body",
                 f'position = Vector3({side * 3.22}, {(h0 + h1) / 2 + 0.62}, {(z0 + z1) / 2})\nshape = SubResource("{rail_shape}")\n')


external("Script", "scripts/city.gd", "city")
external("Script", "scripts/city_lighting.gd", "lighting")
external("Script", "scripts/game_camera.gd", "game_camera")
external("PackedScene", "scenes/player.tscn", "player")
external("PackedScene", "scenes/brazier.tscn", "brazier")
external("Material", "assets/materials/city_paving.tres", "paving_material")
external("Material", "assets/materials/terraced/stone.tres", "stone_material")
external("Material", "assets/materials/court/cobbles.tres", "road_material")
external("Material", "assets/materials/court/flagstones.tres", "plaza_material")
external("PackedScene", "assets/models/city/cathedral_court.glb", "cathedral_court")
external("Shader", "assets/shaders/court_waterfall.gdshader", "court_waterfall_shader")
external("Shader", "assets/shaders/canal_water.gdshader", "water_shader")
external("Shader", "assets/shaders/hd2d_surface.gdshader", "hd2d_shader")
external("Shader", "assets/shaders/hd2d_post.gdshader", "hd2d_post_shader")
for asset in ["townhouse", "cottage", "inn", "market_stall", "cypress", "coconut_palm", "city_fountain", "cathedral", "broadleaf_tree", "stone_planter"]:
    external("PackedScene", f"assets/models/city/{asset}.glb", asset)
for asset in ["canal_townhouse", "canal_bridge", "terrace_stairs", "ornate_lamp", "terrace_rail"]:
    external("PackedScene", f"assets/models/city/terraced/{asset}.glb", asset)

resource("FastNoiseLite", "grass_noise", 'seed = 2815\nfrequency = 0.035\nfractal_octaves = 2\n')
resource("Gradient", "grass_colors", 'colors = PackedColorArray(0.14, 0.2, 0.075, 1, 0.25, 0.31, 0.12, 1)\n')
resource("NoiseTexture2D", "grass_texture", 'width = 256\nheight = 256\nseamless = true\nnoise = SubResource("grass_noise")\ncolor_ramp = SubResource("grass_colors")\n')
resource("ShaderMaterial", "grass", 'shader = ExtResource("hd2d_shader")\nshader_parameter/albedo_texture = SubResource("grass_texture")\nshader_parameter/albedo_tint = Color(0.82, 0.92, 0.72, 1)\nshader_parameter/texture_scale = 0.52\nshader_parameter/pixels_per_tile = 36.0\nshader_parameter/color_levels = 8.0\nshader_parameter/roughness = 0.86\nshader_parameter/specular_strength = 0.06\nshader_parameter/pattern_mode = 3\n')
resource("TorusMesh", "plaza_border", 'inner_radius = 3.15\nouter_radius = 3.28\nrings = 64\nring_segments = 8\nmaterial = ExtResource("stone_material")\n')
resource("ShaderMaterial", "water", 'shader = ExtResource("water_shader")\n')
resource("PlaneMesh", "canal_mesh", 'size = Vector2(100, 5)\nmaterial = SubResource("water")\n')
resource("CylinderMesh", "fountain_water", 'top_radius = 1.8\nbottom_radius = 1.8\nheight = 0.025\nradial_segments = 48\nmaterial = SubResource("water")\n')
resource("StandardMaterial3D", "droplet", 'shading_mode = 0\nalbedo_color = Color(0.46, 0.7, 0.72, 1)\n')
resource("SphereMesh", "drop", 'radius = 0.035\nheight = 0.1\nradial_segments = 6\nrings = 3\nmaterial = SubResource("droplet")\n')
resource("ProceduralSkyMaterial", "sky_material", '''sky_top_color = Color(0.25, 0.47, 0.7, 1)
sky_horizon_color = Color(0.68, 0.79, 0.87, 1)
ground_bottom_color = Color(0.15, 0.18, 0.15, 1)
ground_horizon_color = Color(0.68, 0.79, 0.87, 1)''')
resource("Sky", "sky", 'sky_material = SubResource("sky_material")\n')
resource("Environment", "environment", '''background_mode = 2
sky = SubResource("sky")
ambient_light_source = 2
ambient_light_energy = 0.48
tonemap_mode = 2
reflected_light_source = 1
fog_enabled = true
fog_mode = 1
fog_depth_begin = 38.0
fog_depth_end = 96.0
fog_light_color = Color(0.32, 0.42, 0.62, 1)
glow_enabled = true
glow_intensity = 0.55
glow_bloom = 0.05
glow_hdr_threshold = 1.05
ssao_enabled = true
ssao_radius = 0.65
ssao_intensity = 1.25
adjustment_enabled = true
adjustment_contrast = 1.16
adjustment_saturation = 0.94
tonemap_exposure = 0.85''')
resource("ShaderMaterial", "hd2d_post", 'shader = ExtResource("hd2d_post_shader")\n')
resource("SphereShape3D", "gate_range", 'radius = 2.3\n')
resource("StyleBoxFlat", "panel", '''bg_color = Color(0.025, 0.04, 0.05, 0.87)
content_margin_left = 18.0
content_margin_right = 18.0
content_margin_top = 12.0
content_margin_bottom = 12.0
border_width_left = 2
border_color = Color(0.76, 0.61, 0.35, 1)''')

node("City", "Node3D", None, 'script = ExtResource("city")\n')
node("Lighting", "Node3D", ".", 'script = ExtResource("lighting")\n')
node("WorldEnvironment", "WorldEnvironment", "Lighting", 'environment = SubResource("environment")\n')
node("Sun", "DirectionalLight3D", "Lighting", 'light_color = Color(1, 0.78, 0.52, 1)\nlight_energy = 0.86\nshadow_enabled = true\nshadow_opacity = 0.68\nshadow_blur = 1.8\ndirectional_shadow_max_distance = 75.0\ndirectional_shadow_blend_splits = true\n')
node("Moon", "DirectionalLight3D", "Lighting", 'light_color = Color(0.48, 0.59, 0.87, 1)\nshadow_enabled = true\ndirectional_shadow_max_distance = 70.0\n')
node("CameraRig", "Node3D", ".", 'position = Vector3(0, 0.8, 7)\nrotation_degrees = Vector3(-25, 0, 0)\n')
node("Camera3D", "Camera3D", "CameraRig", 'position = Vector3(0, 0, 32.5)\ncurrent = true\nfov = 22.0\nfar = 160.0\nscript = ExtResource("game_camera")\n')

box("NorthGround", "0, -0.3, -11.25", "76, 0.6, 45.5", collision=True)
box("SouthGround", "0, -0.3, 27.25", "76, 0.6, 21.5", collision=True)
box("DistantGround", "0, -2.3, 0", "180, 0.3, 150", "grass")
box("CanalBed", "0, -2.1, 14", "100, 0.2, 5", "stone")
box("NorthAvenue", "0, 0.02, -8.75", "6.5, 0.04, 40.5", "road", collision=True)
box("SouthAvenue", "0, 0.02, 27", "6.5, 0.04, 21", "road", collision=True)
box("MarketStreet", "0, 0.025, 5", "63, 0.05, 5.5", "road", collision=True)
box("CanalPromenadeNorth", "0, 0.025, 9.9", "63, 0.05, 3.1", "road", collision=True)
box("CanalPromenadeSouth", "0, 0.025, 18.1", "63, 0.05, 3.1", "road", collision=True)
node("Plaza", "CSGCylinder3D", ".", 'position = Vector3(0, 0.04, -1)\nradius = 10.5\nheight = 0.08\nsides = 64\nuse_collision = true\nmaterial = ExtResource("plaza_material")\n')
node("PlazaBorder", "MeshInstance3D", ".", 'position = Vector3(0, 0.11, -1)\nmesh = SubResource("plaza_border")\n')
node("Canal", "MeshInstance3D", ".", 'position = Vector3(0, -0.8, 14)\nmesh = SubResource("canal_mesh")\ncast_shadow = 0\n')
for name, x in [("MainBridge", 0), ("WestBridge", -23)]:
    bridge(name, x, 14)
for z in [11.4, 16.6]:
    for index, (x, width) in enumerate([(-30, 7), (-11.5, 16), (18, 29)]):
        box(f"CanalBank{z}_{index}", f"{x}, 0.08, {z}", f"{width}, 0.16, 0.35", "stone", collision=True)
        box(f"CanalQuay{z}_{index}", f"{x}, -0.6, {z}", f"{width}, 1.2, 0.45", "paving")
        balustrade(f"CanalRailing{z}_{index}", x, z, width)
for x in [-33, 33]:box("CityWall" + str(x), f"{x}, 1.1, 0", "0.8, 2.2, 75", "paving", collision=True)
for z in [-34, 37]:box("CityEnd" + str(z), f"0, 1.1, {z}", "67, 2.2, 0.8", "paving", collision=True)

model("Fountain", "city_fountain", 0, -1, collision=(4.3, 0.9, 4.3))
node("Water", "MeshInstance3D", "Fountain", 'position = Vector3(0, 0.47, 0)\nmesh = SubResource("fountain_water")\n')
node("Spray", "CPUParticles3D", "Fountain", '''position = Vector3(0, 2.05, 0)
amount = 32
lifetime = 1.2
preprocess = 1.2
mesh = SubResource("drop")
direction = Vector3(0, 1, 0)
spread = 45.0
gravity = Vector3(0, -4, 0)
initial_velocity_min = 0.4
initial_velocity_max = 1.5
cast_shadow = 0''')
# Raise the approved terrace so its supports meet the lower town level.
court_height = 13.08
court_z = -23.3
layout = json.loads((ROOT / "art_source/cathedral_court_geometry.json").read_text())
model("Cathedral", "cathedral", 0, -24, collision=(15.5, 13.2, 8.8), y=court_height, collision_z=-2.7)
model("CathedralCourt", "cathedral_court", 0, court_z, y=court_height)
node("Body", "StaticBody3D", "CathedralCourt")
# One convex deck and slope colliders avoid exposing decorative tread edges to physics.
deck = [(x, y, z) for x, z in layout["deck_outline"] for y in (-0.5, 0.0)]
coordinates = ", ".join(f"{v:.6f}" for point in deck for v in point)
resource("ConvexPolygonShape3D", "court_deck", f'points = PackedVector3Array({coordinates})\n')
node("Deck", "CollisionShape3D", "CathedralCourt/Body", 'shape = SubResource("court_deck")\n')
resource("BoxShape3D", "court_pier", 'size = Vector3(1.38, 12.35, 1.75)\n')
for row in [-4.75, 4.7]:
    for x in [-9.2, -4.6, 0, 4.6, 9.2]:
        node(f"Pier{x}_{row}", "CollisionShape3D", "CathedralCourt/Body",
             f'position = Vector3({x}, -6.825, {-row})\nshape = SubResource("court_pier")\n')
for index, path in enumerate(layout["rail_paths"]):
    for segment, (a, b) in enumerate(zip(path, path[1:])):
        dx, dz = b[0] - a[0], b[2] - a[2]
        identity = f"court_rail_{index}_{segment}"
        resource("BoxShape3D", identity, f'size = Vector3({hypot(dx, dz) + 0.09}, 1.35, 0.4)\n')
        center = [(a[k] + b[k]) / 2 for k in range(3)]
        node(identity, "CollisionShape3D", "CathedralCourt/Body",
             f'position = Vector3({center[0]}, {center[1] + 0.66}, {center[2]})\nrotation_degrees = Vector3(0, {-degrees(atan2(dz, dx))}, 0)\nshape = SubResource("{identity}")\n')
for index, stair in enumerate(layout["stairs"]):
    top, bottom = stair["godot_top"], stair["godot_bottom"]
    points = [(top[0] + side * stair["width"] / 2, height - inset, depth)
              for side in (-1, 1)
              for height, depth in [(top[1], top[2]), (bottom[1], bottom[2])]
              for inset in (0.0, 0.4)]
    identity = f"court_side_ramp_{index}"
    coordinates = ", ".join(f"{v:.6f}" for point in points for v in point)
    resource("ConvexPolygonShape3D", identity, f'points = PackedVector3Array({coordinates})\n')
    node(identity, "CollisionShape3D", "CathedralCourt/Body", f'shape = SubResource("{identity}")\n')
    resource("BoxShape3D", f"court_landing_{index}", 'size = Vector3(3.3, 0.24, 1.7)\n')
    node(f"Landing{index}", "CollisionShape3D", "CathedralCourt/Body",
         f'position = Vector3({top[0]}, -1.2, {bottom[2] + 0.55})\nshape = SubResource("court_landing_{index}")\n')
    # Reuse eight existing stair modules per side to descend 12 m into the plaza.
    approach = f"CourtApproach{index}"
    node(approach, "Node3D")
    node("Body", "StaticBody3D", approach)
    run = 8 * 3.6 * 0.8
    north_z, south_z = -15.04, 8.0
    for flight in range(8):
        node(f"Flight{flight}", None, approach,
             f'position = Vector3({top[0]}, {flight * 1.5}, {south_z - (flight + 0.5) * run / 8})\nscale = Vector3(0.4, {1.5 / 1.08}, 0.8)\n', "terrace_stairs")
    for side in (0, -1, 1):
        x = top[0] + side * 3.61 * 0.4
        half_width = 1.28 if side == 0 else 0.15
        thickness, above = (0.35, 0.0) if side == 0 else (0.0, 1.85)
        points = [(x + edge * half_width, height + offset, depth)
                  for edge in (-1, 1)
                  for height, depth in [(0.0, south_z), (12.0, north_z)]
                  for offset in (-thickness, above)]
        identity = f"court_approach_{index}_{side}".replace("-", "m")
        coordinates = ", ".join(f"{v:.6f}" for point in points for v in point)
        resource("ConvexPolygonShape3D", identity, f'points = PackedVector3Array({coordinates})\n')
        node(identity, "CollisionShape3D", approach + "/Body", f'shape = SubResource("{identity}")\n')

for x in [-8.8, -5.2, 5.2, 8.8]:
    model("CourtTree" + str(x), "cypress", x, -22.0, collision=(1.2, 2, 1.2), y=court_height)
for x in [-3.9, 3.9]:
    node("CourtFire" + str(x), None, ".", f'position = Vector3({x}, {court_height}, -23.0)\n', "brazier")
# Existing water shader supplies the headwater; the waterfall uses the approved shader.
resource("PlaneMesh", "court_headwater_mesh", 'size = Vector2(3, 3.7)\nmaterial = SubResource("water")\n')
node("CourtHeadwater", "MeshInstance3D", ".", f'position = Vector3(14.2, {court_height + 0.04}, -12.55)\nmesh = SubResource("court_headwater_mesh")\ncast_shadow = 0\n')
resource("ShaderMaterial", "court_falling_water", 'shader = ExtResource("court_waterfall_shader")\n')
resource("QuadMesh", "court_waterfall_mesh", 'size = Vector2(2.4, 15)\nmaterial = SubResource("court_falling_water")\n')
node("CourtWaterfall", "MeshInstance3D", ".", f'position = Vector3(14.2, {court_height - 7.47}, -10.68)\nmesh = SubResource("court_waterfall_mesh")\ncast_shadow = 0\n')
node("CourtSpray", "CPUParticles3D", ".", 'position = Vector3(14.2, -0.4, -10.3)\namount = 36\nlifetime = 1.8\npreprocess = 1.8\nemission_shape = 1\nemission_box_extents = Vector3(1.4, 0.15, 0.55)\nmesh = SubResource("drop")\ndirection = Vector3(0, 1, 0)\nspread = 55.0\ngravity = Vector3(0, -0.5, 0)\ninitial_velocity_min = 0.35\ninitial_velocity_max = 0.85\ncast_shadow = 0\n')
node("TempleGate", "Area3D", ".", f'position = Vector3(0, {court_height + 1}, -21)\ncollision_layer = 0\ncollision_mask = 2\n')
node("Range", "CollisionShape3D", "TempleGate", 'shape = SubResource("gate_range")\n')

for side, x, rotation in [("West", -15, 90), ("East", 15, -90)]:
    for index, z in enumerate([-10, -2, 6, 25, 33]):
        kind = ["townhouse", "inn", "cottage"][index % 3]
        if index in (2, 3):
            house_x = (-16 if x < 0 else 16) if index == 2 else (-11.5 if x < 0 else 11.5)
            house_z = 6.0 if index == 2 else (24.5 if x < 0 else 25.5)
            model(side + "House" + str(index), "canal_townhouse", house_x,
                  house_z, 0, (5.2, 5.4, 4.4))
            node("WindowLight", "OmniLight3D", side + "House" + str(index),
                 'position = Vector3(1.45, 3.3, 2.4)\nlight_color = Color(1, 0.48, 0.16, 1)\nlight_energy = 0.0\nomni_range = 4.0\nomni_attenuation = 1.5\n')
            nodes[-1] = nodes[-1].replace('type="OmniLight3D"', 'type="OmniLight3D" groups=["city_window_lights"]')
        else:
            model(side + "House" + str(index), kind, x * (1.3 if index == 0 else 1.0), z, rotation, (5.2, 4, 4.4))
        box(side + "Path" + str(index), f"{x / 2}, 0.025, {z}", "12, 0.05, 2", material="road", collision=True)
    for index, z in enumerate([-12, 1, 24, 33]):
        model(side + "OuterHouse" + str(index), "cottage" if index % 2 else "townhouse", x * 1.75, z, rotation, (5.2, 4, 4.4))
for index, (x, z) in enumerate([(-6.5, 1.4), (6.5, 1.4), (-6.5, -6.5), (6.5, -6.5)]):
    model("Market" + str(index), "market_stall", x, z, collision=(2.6, 1.8, 1.6))
for index, (x, z) in enumerate([(-8, 0), (8, 0), (-7, -12), (7, -12), (-14, 21), (14, 21), (-23, 8), (23, 8), (-23, 20), (23, 20),(-23,-20),(23,-20)]):
    model("Tree" + str(index), "cypress", x, z, collision=(1.2, 2, 1.2))
for index, (x, z) in enumerate([(-19, -5), (19, -5), (-17, 8), (17, 8), (-23, -23), (23, -23)]):
    model("Broadleaf" + str(index), "broadleaf_tree", x, z, rotation=index * 73, collision=(1.55, 2, 1.55))
for index, (x, z) in enumerate([(-27, -27), (27, -27), (-27, 27), (27, 27)]):
    model("Palm" + str(index), "coconut_palm", x, z, rotation=index * 71, collision=(1.2, 5.2, 1.2))
for index, (x, z) in enumerate([(-4, -1), (4, -1), (-5.5, -8), (5.5, -8), (-5.5, 9.2), (5.5, 9.2)]):
    model("Flowers" + str(index), "stone_planter", x, z, collision=(1.5, 0.5, 1.5))
for index, (x, z) in enumerate([(-4.5, 8), (4.5, 8), (-5, -9), (5, -9), (-8, -16), (8, -16), (-4.5, 19), (4.5, 19), (-4.5, 29), (4.5, 29), (-22, 8), (22, 8), (-22, 20), (22, 20), (-2.75, 14), (2.75, 14)]):
    lamp_y = 1.09 if z == 14 else (court_height if z <= -15.6 and abs(x) < 11 else 0)
    model("Lamp" + str(index), "ornate_lamp", x, z, collision=(0.65, 2.8, 0.65), y=lamp_y)
    # Emit below the opaque lantern housing so it does not occlude its own shadow light.
    node("Light", "OmniLight3D", "Lamp" + str(index), 'position = Vector3(0.48, 2.55, 0)\nlight_color = Color(1, 0.53, 0.2, 1)\nlight_energy = 0.0\nomni_range = 5.8\nomni_attenuation = 1.25\nshadow_enabled = true\nshadow_opacity = 0.88\nshadow_normal_bias = 0.6\nomni_shadow_mode = 1\ndistance_fade_enabled = true\ndistance_fade_begin = 34.0\ndistance_fade_length = 10.0\ndistance_fade_shadow = 26.0\n')
    nodes[-1] = nodes[-1].replace('type="OmniLight3D"', 'type="OmniLight3D" groups=["city_lamps"]')

node("Player", None, ".", 'position = Vector3(0, 0.05, 7)\ncamera = NodePath("../CameraRig/Camera3D")\n', "player")
nodes[-1] = nodes[-1].replace('parent="." instance=', 'parent="." node_paths=PackedStringArray("camera") instance=')
node("HD2DPostLayer", "CanvasLayer", ".", 'layer = 1\n')
node("PostRect", "ColorRect", "HD2DPostLayer", 'anchors_preset = 15\nanchor_right = 1.0\nanchor_bottom = 1.0\ngrow_horizontal = 2\ngrow_vertical = 2\nmouse_filter = 2\nmaterial = SubResource("hd2d_post")\n')
node("Interface", "CanvasLayer", ".", 'layer = 5\n')
node("HUD", "Control", "Interface", 'layout_mode = 3\nanchors_preset = 15\nanchor_right = 1.0\nanchor_bottom = 1.0\ngrow_horizontal = 2\ngrow_vertical = 2\nmouse_filter = 2\n')
node("TitlePanel", "PanelContainer", "Interface/HUD", 'offset_left = 28.0\noffset_top = 24.0\noffset_right = 340.0\nmouse_filter = 2\ntheme_override_styles/panel = SubResource("panel")\n')
node("Labels", "VBoxContainer", "Interface/HUD/TitlePanel", 'layout_mode = 2\nmouse_filter = 2\n')
node("Title", "Label", "Interface/HUD/TitlePanel/Labels", 'layout_mode = 2\ntheme_override_font_sizes/font_size = 28\ntext = "V A N I T A S"\n')
node("Subtitle", "Label", "Interface/HUD/TitlePanel/Labels", 'layout_mode = 2\ntheme_override_colors/font_color = Color(0.87, 0.77, 0.56, 1)\ntext = "Thành phố Bình Minh · Quảng trường"\n')
for name, top, text, size in [("Clock", 30, "16:00 · Ngày / đêm", 22), ("RollStatus", 64, "Ctrl · Lăn né sẵn sàng", 15)]:
    node(name, "Label", "Interface/HUD", f'anchor_left = 1.0\nanchor_right = 1.0\noffset_left = -330.0\noffset_right = -28.0\noffset_top = {top}.0\noffset_bottom = {top + 30}.0\nmouse_filter = 2\ntheme_override_colors/font_color = Color(0.95, 0.85, 0.64, 1)\ntheme_override_colors/font_shadow_color = Color(0, 0, 0, 1)\ntheme_override_constants/shadow_offset_y = 2\ntheme_override_font_sizes/font_size = {size}\ntext = "{text}"\nhorizontal_alignment = 2\n')
node("Controls", "PanelContainer", "Interface/HUD", 'anchor_left = 0.5\nanchor_top = 1.0\nanchor_right = 0.5\nanchor_bottom = 1.0\noffset_left = -410.0\noffset_top = -92.0\noffset_right = 410.0\noffset_bottom = -24.0\nmouse_filter = 2\ntheme_override_styles/panel = SubResource("panel")\n')
node("Hint", "Label", "Interface/HUD/Controls", 'layout_mode = 2\ntext = "WASD: đi · Shift: chạy · F: rút/tra kiếm · Space: nhảy · Ctrl: lăn · Chuột trái: chém\\nLăn chuột: zoom · E: vào đền · N: đổi buổi · P: dừng giờ · V: đổi kiểu HD-2D · R: về quảng trường · Esc: thoát"\nhorizontal_alignment = 1\n')
node("GateHint", "Label", "Interface/HUD", 'visible = false\nanchor_left = 0.5\nanchor_right = 0.5\nanchor_top = 1.0\nanchor_bottom = 1.0\noffset_left = -300.0\noffset_right = 300.0\noffset_top = -138.0\noffset_bottom = -102.0\ntheme_override_font_sizes/font_size = 20\ntheme_override_colors/font_color = Color(1, 0.83, 0.48, 1)\ntext = "E · Vào Đền Tro"\nhorizontal_alignment = 1\nmouse_filter = 2\n')

body = "\n".join(resources) + "\n" + "\n".join(nodes)
steps = body.count("[ext_resource ") + body.count("[sub_resource ") + 1
(ROOT / "scenes" / "city.tscn").write_text(f"[gd_scene load_steps={steps} format=3]\n\n" + body.rstrip() + "\n")
print("City scene written:", len(nodes), "nodes")
