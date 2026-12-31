"""Write the editable city scene using the models exported by build_city.py."""

from pathlib import Path
import argparse
from math import atan2, ceil, degrees, hypot, tau
from random import Random
import re
import json

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--proposal", type=Path, help="Build from layout.json and streets.tscn in a proposal directory")
args = parser.parse_args()
proposal = args.proposal.resolve() if args.proposal else None
if proposal and not proposal.is_relative_to(ROOT / "art_source/proposals"):
    parser.error("Proposal output must stay under art_source/proposals")
if proposal and not (proposal / "streets.tscn").is_file():
    parser.error("Build proposal streets.tscn first with tools/build_town_streets.gd")
scene_path = proposal / "city.tscn" if proposal else ROOT / "scenes/city.tscn"
forest_path = proposal / "forest.json" if proposal else ROOT / "assets/data/city_forest.json"
streets_path = (proposal / "streets.tscn").relative_to(ROOT).as_posix() if proposal else "assets/models/octopath_town/streets.tscn"
resources = []
nodes = []
terrain_layout = json.loads((ROOT / "art_source/natural_city_geometry.json").read_text())
city_blocks = json.loads((proposal / "layout.json" if proposal else ROOT / "assets/data/city_blocks.json").read_text())
# Use the unfiltered source placements, so moving a street restores eligible trees.
def tree_outside_town(tree):
    x, z = tree[0], tree[2]
    for _, _, bx, bz, _ in city_blocks["buildings"]:
        if abs(x - bx) < 6.0 and abs(z - bz) < 6.0:
            return False
    for road in city_blocks["roads"]:
        for a, b in zip(road["points"], road["points"][1:]):
            dx, dz = b[0] - a[0], b[1] - a[1]
            t = max(0.0, min(1.0, ((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz)))
            if hypot(x - a[0] - t * dx, z - a[1] - t * dz) < road["width"] / 2 + road.get("sidewalk_width", 1.1) + 1.1:
                return False
    return True

forest = [tree for tree in terrain_layout["tree_placements"] if tree_outside_town(tree)]


def ground_height(x, z):
    step = terrain_layout["sample_step"]
    samples = terrain_layout["height_samples"]
    ix = max(0, min(len(samples) - 1.001, (x + 150) / step))
    iz = max(0, min(len(samples) - 1.001, (z + 150) / step))
    i, j = int(ix), int(iz)
    a = samples[j][i] * (1 - ix + i) + samples[j][i + 1] * (ix - i)
    b = samples[j + 1][i] * (1 - ix + i) + samples[j + 1][i + 1] * (ix - i)
    return round(a * (1 - iz + j) + b * (iz - j), 4)


spawn_x, spawn_z = (0, 65.5) if proposal else (0, 7)
spawn_y = ground_height(spawn_x, spawn_z) if proposal else 0.0


# Distant forest belts reuse the existing batched tree renderer and colliders.
backdrop = json.loads((ROOT / "assets/data/city_backdrop.json").read_text())
backdrop_random = Random(backdrop["seed"])
for region in backdrop["forest_regions"]:
    left, right, north, south = region["bounds_xz"]
    added = 0
    for _ in range(region["count"] * 30):
        if added == region["count"]:
            break
        x, z = backdrop_random.uniform(left, right), backdrop_random.uniform(north, south)
        y = ground_height(x, z)
        if y < 1.0 or max(abs(ground_height(x + 1, z) - ground_height(x - 1, z)), abs(ground_height(x, z + 1) - ground_height(x, z - 1))) > 2.4:
            continue
        if any(hypot(x - tree[0], z - tree[2]) < backdrop["minimum_spacing"] for tree in forest):
            continue
        forest.append([round(x, 3), y, round(z, 3), round(backdrop_random.uniform(*backdrop["scale_range"]), 3), round(backdrop_random.uniform(0, tau), 4)])
        added += 1
    print(f"Backdrop {region['name']}: {added} trees")
forest_path.write_text(json.dumps(forest, separators=(",", ":")) + "\n")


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


def bridge(name, x, z, rotation=0):
    model(name, "canal_bridge", x, z, rotation)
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
external("Script", "scripts/city_forest.gd", "forest")
external("Script", "scripts/city_building.gd", "building_visibility")
external("Script", "scripts/game_camera.gd", "game_camera")
if "color_profile" in city_blocks:
    external("Script", "scripts/octopath_color_reference.gd", "color_reference")
external("PackedScene", "scenes/player.tscn", "player")
external("PackedScene", "scenes/brazier.tscn", "brazier")
external("PackedScene", "scenes/city_atmosphere.tscn", "atmosphere")
external("Material", "assets/materials/city_paving.tres", "paving_material")
external("Material", "assets/materials/terraced/stone.tres", "stone_material")
external("Material", "assets/materials/court/cobbles.tres", "road_material")
external("Material", "assets/materials/court/flagstones.tres", "plaza_material")
external("PackedScene", "assets/models/city/cathedral_court.glb", "cathedral_court")
external("PackedScene", "assets/models/city/natural_city_terrain.glb", "natural_terrain")
external("PackedScene", streets_path, "town_streets")
wall_source = "assets/octopath/Environment/Resource/Modular/EnvMdr_Castle_A/StaticMesh/EnvMdrMD_Castle_A_Wall_A_Loop.gltf"
if "walls" in city_blocks:
    external("PackedScene", wall_source, "castle_wall")
    external("Texture2D", "assets/materials/city_limestone.png", "fortress_texture")
external("Shader", "tools/octopath_material_templates/reference_post.gdshader" if "color_profile" in city_blocks else "assets/shaders/hd2d_post.gdshader", "hd2d_post_shader")
for asset in ["cypress", "cathedral", "broadleaf_tree"]:
    external("PackedScene", f"assets/models/city/{asset}.glb", asset)
for asset in ["canal_bridge", "terrace_stairs", "ornate_lamp", "terrace_rail"]:
    external("PackedScene", f"assets/models/city/terraced/{asset}.glb", asset)

# Fitted imported Octopath assets; prefab owns its static collider.
town_sources = json.loads((ROOT / "assets/models/octopath_town/sources.json").read_text())
for asset in town_sources:
    external("PackedScene", f"assets/models/octopath_town/{asset['key']}.tscn", "ot_" + asset["key"])
town_dimensions = {entry["key"]: entry["size_metres"] for entry in json.loads((ROOT / "assets/models/octopath_town/dimensions.json").read_text())}


resource("TorusMesh", "plaza_border", 'inner_radius = 3.15\nouter_radius = 3.28\nrings = 64\nring_segments = 8\nmaterial = ExtResource("stone_material")\n')
resource("StandardMaterial3D", "droplet", 'shading_mode = 0\nalbedo_color = Color(0.65, 0.75, 0.72, 1)\ntransparency = 1\nvertex_color_use_as_albedo = true\n')
resource("SphereMesh", "drop", 'radius = 0.018\nheight = 0.038\nradial_segments = 6\nrings = 3\nmaterial = SubResource("droplet")\n')
resource("Gradient", "spray_fade", 'offsets = PackedFloat32Array(0, 0.18, 1)\ncolors = PackedColorArray(1, 1, 1, 0, 1, 1, 1, 0.55, 1, 1, 1, 0)\n')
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
fog_depth_begin = 85.0
fog_depth_end = 200.0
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
if "color_profile" in city_blocks:
    node("ColorReference", "Node", ".", f'script = ExtResource("color_reference")\nprofile_path = "{city_blocks["color_profile"]}"\n')
node("WorldEnvironment", "WorldEnvironment", "Lighting", 'environment = SubResource("environment")\n')
node("Sun", "DirectionalLight3D", "Lighting", 'light_color = Color(1, 0.78, 0.52, 1)\nlight_energy = 0.86\nshadow_enabled = true\nshadow_opacity = 0.68\nshadow_blur = 1.8\ndirectional_shadow_max_distance = 75.0\ndirectional_shadow_blend_splits = true\n')
node("Moon", "DirectionalLight3D", "Lighting", 'light_color = Color(0.48, 0.59, 0.87, 1)\nshadow_enabled = true\ndirectional_shadow_max_distance = 70.0\n')
node("CameraRig", "Node3D", ".", f'position = Vector3({spawn_x}, {spawn_y + 0.8}, {spawn_z})\nrotation_degrees = Vector3({-30 if proposal else -25}, 0, 0)\n')
node("Camera3D", "Camera3D", "CameraRig", f'position = Vector3(0, 0, {38.0 if proposal else 32.5})\ncurrent = true\nfov = 24.0\nfar = 340.0\nscript = ExtResource("game_camera")\n')

model("NaturalLandscape", "natural_terrain", 0, 0)
node("Forest", "Node3D", "NaturalLandscape", f'script = ExtResource("forest")\nplacements_path = "res://{forest_path.relative_to(ROOT).as_posix()}"\n')
node("Atmosphere", None, ".", instance="atmosphere")
box("NorthAvenue", "0, 0.02, -8.75", "6.5, 0.04, 40.5", "road", collision=True)
node("TownStreets", None, ".", instance="town_streets")
box("MarketStreet", "0, 0.025, 5", "63, 0.05, 5.5", "road", collision=True)
box("CanalPromenadeNorth", "0, 0.025, 9.9", "63, 0.05, 3.1", "road", collision=True)
box("CanalPromenadeSouth", "0, 0.025, 18.1", "63, 0.05, 3.1", "road", collision=True)
node("Plaza", "CSGCylinder3D", ".", 'position = Vector3(0, 0.04, -1)\nradius = 10.5\nheight = 0.08\nsides = 64\nuse_collision = true\nmaterial = ExtResource("plaza_material")\n')
node("PlazaBorder", "MeshInstance3D", ".", 'position = Vector3(0, 0.11, -1)\nmesh = SubResource("plaza_border")\n')
for name, x in [("MainBridge", 0), ("WestBridge", -23)]:
    bridge(name, x, 14)
bridge("EastGardenBridge", 39, 2, 90)
for z in [11.4, 16.6]:
    for index, (x, width) in enumerate([(-30, 7), (-11.5, 16), (18, 29)]):
        box(f"CanalBank{z}_{index}", f"{x}, 0.08, {z}", f"{width}, 0.16, 0.35", "stone", collision=True)
        box(f"CanalQuay{z}_{index}", f"{x}, -0.6, {z}", f"{width}, 1.2, 0.45", "paving")
        balustrade(f"CanalRailing{z}_{index}", x, z, width)

model("Fountain", "ot_fountain", 0, -1)
for index, x in enumerate((-2.0, 2.0)):
    node("BasinGlow" + str(index), "OmniLight3D", "Fountain",
         f'position = Vector3({x}, 1.4, 1.5)\nlight_color = Color(0.32, 0.65, 0.85, 1)\nlight_energy = 0.0\nomni_range = 4.8\nomni_attenuation = 1.4\n')
    nodes[-1] = nodes[-1].replace(']\n', ' groups=["city_window_lights"]]\n', 1)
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
    # Meet the landing's southern edge, rather than ending behind its riser.
    north_z, south_z = court_z + bottom[2] + 0.55 + 1.7 / 2, 8.0
    run = south_z - north_z
    for flight in range(8):
        node(f"Flight{flight}", None, approach,
             f'position = Vector3({top[0]}, {flight * 1.5}, {south_z - (flight + 0.5) * run / 8})\nscale = Vector3(0.4, {1.5 / 1.08}, {run / (8 * 3.6)})\n', "terrace_stairs")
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
# The continuous landscape supplies the stream and waterfall geometry.
node("CourtSpray", "CPUParticles3D", ".", 'position = Vector3(14.2, -0.2, -9.6)\namount = 52\nlifetime = 1.35\npreprocess = 1.35\ncolor_ramp = SubResource("spray_fade")\nemission_shape = 1\nemission_box_extents = Vector3(1.4, 0.15, 0.55)\nmesh = SubResource("drop")\ndirection = Vector3(0, 1, 0)\nspread = 55.0\ngravity = Vector3(0, -0.5, 0)\ninitial_velocity_min = 0.35\ninitial_velocity_max = 0.85\ncast_shadow = 0\n')
node("TempleReturn", "Marker3D", ".", f'position = Vector3(0, {court_height + 0.05:.2f}, -18)\n')
node("TempleGate", "Area3D", ".", f'position = Vector3(0, {court_height + 1}, -21)\ncollision_layer = 0\ncollision_mask = {0 if proposal else 2}\n')
node("Range", "CollisionShape3D", "TempleGate", 'shape = SubResource("gate_range")\n')

# New three-district plan: market west, civic garden east, canal homes south.
for name, kind, x, z, yaw in city_blocks["buildings"]:
    floor = ground_height(x, z)
    if proposal:
        width, _, depth = town_dimensions[kind]
        heights = [ground_height(x + dx, z + dz) for dx in (-width / 2, width / 2) for dz in (-depth / 2, depth / 2)]
        floor = max(floor, *heights)
        height = floor - min(heights) + 0.2
        box(name + "Foundation", f"{x}, {floor - height / 2}, {z}", f"{width * 0.94}, {height}, {depth * 0.94}", "stone", collision=True)
    model(name, "ot_" + kind, x, z, yaw, y=floor)
    nodes[-2] = nodes[-2].rstrip() + '\nscript = ExtResource("building_visibility")\n\n'
    porch_z = town_dimensions[kind][2] / 2 + 0.2
    node("PorchLight", "OmniLight3D", name,
         f'position = Vector3(0, 1.8, {porch_z})\nlight_color = Color(1, 0.56, 0.25, 1)\nlight_energy = 0.0\nomni_range = 4.0\nomni_attenuation = 1.4\ndistance_fade_enabled = true\ndistance_fade_begin = 28.0\ndistance_fade_length = 8.0\n')
    nodes[-1] = nodes[-1].replace(']\n', ' groups=["city_window_lights"]]\n', 1)
    if kind in ["house_tall", "merchant_house", "guild"]:
        node("UpperFacadeLight", "OmniLight3D", name,
             f'position = Vector3(0, 5.6, {porch_z + 0.5})\nlight_color = Color(1, 0.62, 0.32, 1)\nlight_energy = 0.0\nomni_range = 4.0\nomni_attenuation = 1.5\ndistance_fade_enabled = true\ndistance_fade_begin = 28.0\ndistance_fade_length = 8.0\n')
        nodes[-1] = nodes[-1].replace(']\n', ' groups=["city_window_lights"]]\n', 1)
node("ClockFaceLight", "OmniLight3D", "Clocktower", 'position = Vector3(0, 7.5, 2.8)\nlight_color = Color(1, 0.65, 0.3, 1)\nmetadata/night_energy_scale = 5.0\nlight_energy = 0.0\nomni_range = 5.6\nomni_attenuation = 1.3\ndistance_fade_enabled = true\ndistance_fade_begin = 32.0\ndistance_fade_length = 8.0\n')
nodes[-1] = nodes[-1].replace(']\n', ' groups=["city_window_lights"]]\n', 1)
node("ClockSquareLight", "OmniLight3D", "Clocktower", 'position = Vector3(0, 3.0, 5)\nlight_color = Color(1, 0.62, 0.32, 1)\nmetadata/night_energy_scale = 3.0\nlight_energy = 0.0\nomni_range = 7.5\nomni_attenuation = 1.2\n')
nodes[-1] = nodes[-1].replace(']\n', ' groups=["city_window_lights"]]\n', 1)
# Shop signs are attached at facade height and never create floating colliders.
for name, kind, x, z, yaw in city_blocks["buildings"]:
    sign = "sign_inn" if name == "WestInn" else ("sign_weapon" if name == "WestWorkshop" else ("sign_bar" if name == "EastHouse" or kind == "merchant_house" else "sign_item"))
    if name not in ["WestInn", "WestWorkshop", "WestBakery", "EastHouse"] and kind not in ["shop", "merchant_house"]:
        continue
    depth = town_dimensions[kind][2]
    node("ShopSign", None, name, f'position = Vector3(1.5, 2.2, {depth / 2 + 0.1})\n', "ot_" + sign)
for name, kind, x, z, yaw in city_blocks.get("decorations", []):
    model(name, "ot_" + kind, x, z, yaw, y=ground_height(x, z))
# Two small cafe tables sit inside the garden rather than on a through street.
for index, x in enumerate((14.5, 19.0)):
    model("CafeTable" + str(index), "ot_table", x, 0)
    for side in (-1, 1):
        model("CafeChair" + str(index) + str(side), "ot_chair", x + side * 1.5, 0, 90 if side < 0 else -90)
    model("CafeBasket" + str(index), "ot_basket", x, 0, y=town_dimensions["table"][1])
# Door-side color varies between streets instead of repeating a single red pot.
for index, (name, kind, x, z, yaw) in enumerate(city_blocks["buildings"]):
    if kind == "clocktower":
        continue
    front = z + (town_dimensions[kind][2] / 2 + 0.35) * (1 if yaw == 0 else -1)
    model(name + "WhitePot", "ot_white_flowers" if index % 2 else "ot_yellow_flowers", x + 1.6, front, y=ground_height(x + 1.6, front))
    model(name + "DoorFlowers", "ot_flowers", x - 1.8, front, y=ground_height(x - 1.8, front))
for index, (x, z) in enumerate([(-15, -4), (-20, -4), (-15, 3), (-20, 3)]):
    model("Market" + str(index), "ot_stall", x, z)
    for shelf in (-0.6, 0.6):
        model("DisplayBox" + str(index) + str(shelf), "ot_box", x + shelf, z + 0.65)
        model("Produce" + str(index) + str(shelf), "ot_" + ("produce" if index == 3 and shelf > 0 else ["bread", "fish", "grapes", "vegetables"][index]), x + shelf, z + 0.65, y=1.0)
    model("MarketBarrel" + str(index), "ot_barrel", x - 1.6, z + 1.2)
    model("MarketFlowers" + str(index), "ot_flowers", x + 1.65, z + 0.3)
model("MarketWagon", "ot_wagon", -21, 6, 90)
for index, (x, z, yaw) in enumerate([(14, -4, 0), (19, -4, 0), (14, 5, 180), (19, 5, 180), (-7, 19, 0), (7, 19, 0)]):
    model("GardenBench" + str(index), "ot_bench", x, z, yaw)
for index, (x, z) in enumerate([(13, -8), (19, -12), (22, 9), (20, 10), (-7, 22), (7, 22), (-20, -8), (-20, 8)]):
    model("TownTree" + str(index), "ot_tree", x, z, rotation=index * 57, y=ground_height(x, z))
for index, (x, z) in enumerate([(14, -3), (19, -3), (14, 4), (19, 4), (-6, 9), (6, 9), (-7, 23), (7, 23)]):
    model("TownFlowers" + str(index), "ot_planter", x, z, y=0.1)
# Keep seats against the edges of the lanes, away from the main walking line.
for index, (x, z, yaw) in enumerate([(-5.2, 33, 90), (5.2, 33, -90), (-24, 19, 0), (24, 19, 0)]):
    model("StreetBench" + str(index), "ot_bench", x, z, yaw, y=ground_height(x, z))
# Outer trees frame the settlement, leaving central views and walking lanes open.
for index, (x, z) in enumerate([(-29,-15),(29,-15),(-32,3),(32,7),(-22,41),(34,45)]):
    if proposal and not tree_outside_town([x, 0, z]):
        continue
    model("Broadleaf" + str(index), "broadleaf_tree", x, z, rotation=index * 73, collision=(1.55, 2, 1.55), y=ground_height(x, z))
for index, (x, z) in enumerate([(-4.5, 8), (4.5, 8), (-15, -8), (-14, 7), (-8, -16), (8, -16), (-4.5, 19), (4.5, 19), (-4.5, 29.5), (4.5, 29.5), (-22, 8), (19, 7), (-22, 20), (22, 20), (-2.75, 14), (2.75, 14), (-33, 31.5), (33, 31.5), (-20, 40), (28, 43.5), (-5, 43.5), (5, 43.5), (-25, 65.3), (-8, 65.3), (8, 61.8)]):
    lamp_y = 1.09 if z == 14 else (court_height if z <= -15.6 and abs(x) < 11 else ground_height(x, z))
    model("Lamp" + str(index), "ornate_lamp", x, z, collision=(0.65, 2.8, 0.65), y=lamp_y)
    # Emit below the opaque lantern housing so it does not occlude its own shadow light.
    node("Light", "OmniLight3D", "Lamp" + str(index), 'position = Vector3(0.48, 2.55, 0)\nlight_color = Color(1, 0.53, 0.2, 1)\nlight_energy = 0.0\nomni_range = 5.8\nomni_attenuation = 1.25\nshadow_enabled = true\nshadow_opacity = 0.88\nshadow_normal_bias = 0.6\nomni_shadow_mode = 1\ndistance_fade_enabled = true\ndistance_fade_begin = 34.0\ndistance_fade_length = 10.0\ndistance_fade_shadow = 26.0\n')
    nodes[-1] = nodes[-1].replace('type="OmniLight3D"', 'type="OmniLight3D" groups=["city_lamps"]')

# Optional fortifications reuse the imported castle wall, source UVs and texture.
if "walls" in city_blocks:
    wall = city_blocks["walls"]
    resource("StandardMaterial3D", "fortress_stone", 'albedo_texture = ExtResource("fortress_texture")\nalbedo_color = Color(0.38, 0.36, 0.31, 1)\nroughness = 0.92\nuv1_triplanar = true\nuv1_world_triplanar = true\nuv1_scale = Vector3(0.6, 0.6, 0.6)\n')
    document = json.loads((ROOT / wall_source).read_text())
    accessors = [document["accessors"][p["attributes"]["POSITION"]] for mesh in document["meshes"] for p in mesh["primitives"]]
    low = [min(a["min"][axis] for a in accessors) for axis in range(3)]
    high = [max(a["max"][axis] for a in accessors) for axis in range(3)]

    def wall_panel(name, x, z, base, top, length, yaw, thickness=1.5):
        sx, sy, sz = thickness / (high[0] - low[0]), (top - base) / (high[1] - low[1]), length / (high[2] - low[2])
        node(name, "Node3D", ".", f'position = Vector3({x}, {base}, {z})\nrotation_degrees = Vector3(0, {yaw}, 0)\nscript = ExtResource("building_visibility")\n')
        node("Model", None, name,
             f'scale = Vector3({sx}, {sy}, {sz})\nposition = Vector3({-(low[0] + high[0]) * sx / 2}, {-low[1] * sy}, {-(low[2] + high[2]) * sz / 2})\n', "castle_wall")
        shape = name + "Shape"
        resource("BoxShape3D", shape, f'size = Vector3({thickness}, {top - base}, {length})\n')
        node("Body", "StaticBody3D", name)
        node("Shape", "CollisionShape3D", name + "/Body", f'position = Vector3(0, {(top - base) / 2}, 0)\nshape = SubResource("{shape}")\n')
        wall_trim("Core", name, f"0, {(top - base) / 2}, 0", f"{thickness * 0.8}, {top - base}, {length}")

    def wall_trim(name, parent, position, size):
        identity = parent + name + "Mesh"
        resource("BoxMesh", identity, f'size = Vector3({size})\nmaterial = SubResource("fortress_stone")\n')
        node(name, "MeshInstance3D", parent, f'position = Vector3({position})\nmesh = SubResource("{identity}")\n')

    points = wall["outline"]
    for side, (a, b) in enumerate(zip(points, points[1:] + points[:1])):
        distance = hypot(b[0] - a[0], b[1] - a[1])
        count = ceil(distance / 2.0)
        length = distance / count
        yaw = degrees(atan2(b[0] - a[0], b[1] - a[1]))
        for index in range(count):
            t = (index + 0.5) / count
            x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            if side == wall["gate_side"] and abs(x) < wall["gate_width"] / 2 + length / 2:
                continue
            ground = [ground_height(x, z), ground_height(x - 0.8, z), ground_height(x + 0.8, z), ground_height(x, z - 1), ground_height(x, z + 1)]
            base, top = min(ground) - 0.5, max(ground) + wall["height"]
            panel = f"CityWall{side}_{index}"
            wall_panel(panel, x, z, base, top, length + 0.08, yaw)
            # Coping and crenels use the existing limestone material.
            wall_trim("Coping", panel, f"0, {top - base}, 0", f"1.9, 0.25, {length + 0.12}")
            wall_trim("Merlon", panel, f"0, {top - base + 0.65}, 0", "1.65, 1.2, 1.0")

    # Four corner towers and two gate towers; the gate opening has no collider.
    towers = points + [[-wall["gate_width"] / 2 - 2, points[2][1]], [wall["gate_width"] / 2 + 2, points[2][1]]]
    for index, (x, z) in enumerate(towers):
        floor = max(ground_height(x + dx, z + dz) for dx in (-3, 3) for dz in (-3, 3))
        top = floor + wall["height"] + 4
        for side, (dx, dz, yaw) in enumerate([(-3, 0, 0), (3, 0, 0), (0, -3, 90), (0, 3, 90)]):
            wall_panel(f"Watchtower{index}_{side}", x + dx, z + dz, floor - 2, top, 6.4, yaw)
        box(f"TowerDeck{index}", f"{x}, {top}, {z}", "7.3, 0.4, 7.3", "fortress_stone")
        for dx, dz in [(-3, -3), (-3, 0), (-3, 3), (0, -3), (0, 3), (3, -3), (3, 0), (3, 3)]:
            box(f"TowerCrenel{index}_{dx}_{dz}", f"{x + dx}, {top + 0.85}, {z + dz}", "1.35, 1.5, 1.35", "fortress_stone")
    gate_z = points[2][1]
    gate_y = ground_height(0, gate_z)
    box("GateLintel", f"0, {gate_y + 7.7}, {gate_z}", f"{wall['gate_width'] + 5}, 2.2, 2.4", "fortress_stone", collision=True)

node("Player", None, ".", f'position = Vector3({spawn_x}, {spawn_y + 0.05}, {spawn_z})\ncamera = NodePath("../CameraRig/Camera3D")\n', "player")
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
node("Hint", "Label", "Interface/HUD/Controls", 'layout_mode = 2\ntext = "WASD: đi · Shift: chạy · F: rút/tra kiếm · Space: nhảy · Ctrl: lăn · Chuột trái: chém\\nE: vào đền · N: đổi buổi · P: dừng giờ · V: đổi kiểu HD-2D · R: về quảng trường · Esc: thoát"\nhorizontal_alignment = 1\n')
node("GateHint", "Label", "Interface/HUD", 'visible = false\nanchor_left = 0.5\nanchor_right = 0.5\nanchor_top = 1.0\nanchor_bottom = 1.0\noffset_left = -300.0\noffset_right = 300.0\noffset_top = -138.0\noffset_bottom = -102.0\ntheme_override_font_sizes/font_size = 20\ntheme_override_colors/font_color = Color(1, 0.83, 0.48, 1)\ntext = "E · Vào Đền Tro"\nhorizontal_alignment = 1\nmouse_filter = 2\n')

body = "\n".join(resources) + "\n" + "\n".join(nodes)
if proposal:
    body = body.replace("Thành phố Bình Minh · Quảng trường", city_blocks.get("title", "Đô thị mới · Bản đề xuất"))
    body = body.replace("E: vào đền · ", "")
steps = body.count("[ext_resource ") + body.count("[sub_resource ") + 1
scene_path.write_text(f"[gd_scene load_steps={steps} format=3]\n\n" + body.rstrip() + "\n")
print("City scene written:", len(nodes), "nodes", scene_path)
