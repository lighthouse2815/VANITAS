"""Write the editable city scene using the models exported by build_city.py."""

from pathlib import Path
import re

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
    material_ref = f'ExtResource("{material}_material")' if material in {"paving", "stone"} else f'SubResource("{material}")'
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
    width, depth = (length, 0.28) if along_x else (0.28, length)
    box(name + "Base", f"{x}, {y + 0.12}, {z}", f"{width}, 0.24, {depth}", "stone", collision=True)
    box(name + "Cap", f"{x}, {y + 1.0}, {z}", f"{width}, 0.16, {depth}", "stone", collision=True)
    count = max(2, round(length / 0.5))
    for index in range(count + 1):
        offset = (index / count - 0.5) * (length - 0.25)
        px, pz = (x + offset, z) if along_x else (x, z + offset)
        node(name + "Spindle" + str(index), "MeshInstance3D", ".",
             f'position = Vector3({px}, {y + 0.58}, {pz})\nmesh = SubResource("baluster")\n')
    for end in [-0.5, 0.5]:
        px, pz = (x + end * length, z) if along_x else (x, z + end * length)
        box(name + "Post" + str(end), f"{px}, {y + 0.58}, {pz}", "0.45, 1.16, 0.45", "stone", collision=True)
        box(name + "PostCap" + str(end), f"{px}, {y + 1.2}, {pz}", "0.57, 0.14, 0.57", "stone")


external("Script", "scripts/city.gd", "city")
external("Script", "scripts/city_lighting.gd", "lighting")
external("PackedScene", "scenes/player.tscn", "player")
external("Material", "assets/materials/city_paving.tres", "paving_material")
external("Material", "assets/materials/city_stone.tres", "stone_material")
external("Shader", "assets/shaders/canal_water.gdshader", "water_shader")
external("Shader", "assets/shaders/hd2d_surface.gdshader", "hd2d_shader")
for asset in ["townhouse", "cottage", "inn", "market_stall", "cypress", "coconut_palm", "street_lamp", "city_fountain", "cathedral", "broadleaf_tree", "stone_planter"]:
    external("PackedScene", f"assets/models/city/{asset}.glb", asset)

resource("FastNoiseLite", "grass_noise", 'seed = 2815\nfrequency = 0.035\nfractal_octaves = 2\n')
resource("Gradient", "grass_colors", 'colors = PackedColorArray(0.14, 0.2, 0.075, 1, 0.25, 0.31, 0.12, 1)\n')
resource("NoiseTexture2D", "grass_texture", 'width = 256\nheight = 256\nseamless = true\nnoise = SubResource("grass_noise")\ncolor_ramp = SubResource("grass_colors")\n')
resource("ShaderMaterial", "grass", 'shader = ExtResource("hd2d_shader")\nshader_parameter/albedo_texture = SubResource("grass_texture")\nshader_parameter/albedo_tint = Color(0.82, 0.92, 0.72, 1)\nshader_parameter/texture_scale = 0.52\nshader_parameter/pixels_per_tile = 36.0\nshader_parameter/color_levels = 8.0\nshader_parameter/roughness = 0.86\nshader_parameter/specular_strength = 0.06\nshader_parameter/pattern_mode = 3\n')
resource("CylinderMesh", "baluster", 'top_radius = 0.08\nbottom_radius = 0.12\nheight = 0.68\nradial_segments = 8\nmaterial = ExtResource("stone_material")\n')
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
fog_depth_begin = 28.0
fog_depth_end = 78.0
fog_light_color = Color(0.32, 0.42, 0.62, 1)
glow_enabled = true
glow_intensity = 0.42
glow_strength = 0.58
glow_bloom = 0.08
glow_blend_mode = 0
glow_hdr_threshold = 0.82
glow_map_strength = 0.24
adjustment_enabled = true
adjustment_contrast = 1.08
adjustment_saturation = 0.92''')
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
node("Sun", "DirectionalLight3D", "Lighting", 'light_color = Color(1, 0.73, 0.46, 1)\nlight_energy = 1.2\nshadow_enabled = true\nshadow_opacity = 0.86\ndirectional_shadow_max_distance = 75.0\ndirectional_shadow_blend_splits = true\n')
node("Moon", "DirectionalLight3D", "Lighting", 'light_color = Color(0.48, 0.59, 0.87, 1)\nshadow_enabled = true\ndirectional_shadow_max_distance = 70.0\n')
node("CameraRig", "Node3D", ".", 'position = Vector3(0, 0.8, 7)\nrotation_degrees = Vector3(-40, 0, 0)\n')
node("Camera3D", "Camera3D", "CameraRig", 'position = Vector3(0, 0, 24)\ncurrent = true\nfov = 44.0\nfar = 160.0\n')

box("NorthGround", "0, -0.3, -11.25", "76, 0.6, 45.5", "grass", collision=True)
box("SouthGround", "0, -0.3, 27.25", "76, 0.6, 21.5", "grass", collision=True)
box("DistantGround", "0, -0.7, 0", "180, 0.3, 150", "grass")
box("NorthAvenue", "0, 0.02, -8.75", "6.5, 0.04, 40.5", collision=True)
box("SouthAvenue", "0, 0.02, 27", "6.5, 0.04, 21", collision=True)
box("MarketStreet", "0, 0.025, 5", "63, 0.05, 5.5", collision=True)
box("CanalPromenadeNorth", "0, 0.025, 9.9", "63, 0.05, 3.1", collision=True)
box("CanalPromenadeSouth", "0, 0.025, 18.1", "63, 0.05, 3.1", collision=True)
node("Plaza", "CSGCylinder3D", ".", 'position = Vector3(0, 0.04, -1)\nradius = 10.5\nheight = 0.08\nsides = 64\nuse_collision = true\nmaterial = ExtResource("paving_material")\n')
node("PlazaBorder", "MeshInstance3D", ".", 'position = Vector3(0, 0.11, -1)\nmesh = SubResource("plaza_border")\n')
node("Canal", "MeshInstance3D", ".", 'position = Vector3(0, -0.8, 14)\nmesh = SubResource("canal_mesh")\ncast_shadow = 0\n')
for name, x in [("MainBridge", 0), ("WestBridge", -23)]:
    box(name, f"{x}, -0.12, 14", "7, 0.32, 7", collision=True)
    for sign in [-1, 1]:
        balustrade(name + "Rail" + str(sign), x + sign * 3.45, 14, 7, along_x=False)
        node(name + "Arch" + str(sign), "CSGPolygon3D", ".", f'''position = Vector3({x + sign * 3.45 + 0.175}, 0, 14)
rotation_degrees = Vector3(0, 90, 0)
depth = 0.35
polygon = PackedVector2Array(-3.5, -1.2, -3.5, 0.04, 3.5, 0.04, 3.5, -1.2, 3, -1.2, 3, -0.9, 2.4, -0.65, 1.8, -0.45, 1.2, -0.3, 0.6, -0.22, 0, -0.18, -0.6, -0.22, -1.2, -0.3, -1.8, -0.45, -2.4, -0.65, -3, -0.9, -3, -1.2)
material = ExtResource("stone_material")
''')
for z in [11.4, 16.6]:
    for index, (x, width) in enumerate([(-30, 7), (-11.5, 16), (18, 29)]):
        box(f"CanalBank{z}_{index}", f"{x}, 0.25, {z}", f"{width}, 0.5, 0.35", "stone", collision=True)
        box(f"CanalQuay{z}_{index}", f"{x}, -0.6, {z}", f"{width}, 1.2, 0.45", "paving")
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
court_height = 1.08
model("Cathedral", "cathedral", 0, -24, collision=(15.5, 13.2, 8.8), y=court_height, collision_z=-2.7)
box("CathedralFoundation", "0, 0.52, -23.3", "22, 1.04, 15.4", "stone", collision=True)
box("CathedralCourt", "0, 1.06, -23.3", "22, 0.04, 15.4", collision=True)
for index in range(8):
    height = (index + 1) * court_height / 8
    box("CourtStep" + str(index), f"0, {height / 2}, {-12.225 - index * 0.45}", f"6.4, {height}, 0.45")
# A single convex ramp keeps the eight decorative treads walkable.
resource("ConvexPolygonShape3D", "court_ramp", 'points = PackedVector3Array(-3.2, 0, -12, 3.2, 0, -12, -3.2, 0, -15.6, 3.2, 0, -15.6, -3.2, 1.08, -15.6, 3.2, 1.08, -15.6)\n')
node("CourtRamp", "StaticBody3D")
node("Shape", "CollisionShape3D", "CourtRamp", 'shape = SubResource("court_ramp")\n')
for sign in [-1, 1]:
    balustrade("CourtFront" + str(sign), sign * 7.1, -15.6, 7.3, y=court_height)
    balustrade("CourtSide" + str(sign), sign * 10.8, -18.6, 6, y=court_height, along_x=False)
for x in [-8.8, -5.2, 5.2, 8.8]:
    model("CourtTree" + str(x), "cypress", x, -18.0, collision=(1.2, 2, 1.2), y=court_height)
for x in [-3.8, 3.8]:
    model("CourtFlowers" + str(x), "stone_planter", x, -16.4, collision=(1.5, 0.5, 1.5), y=court_height)
node("TempleGate", "Area3D", ".", f'position = Vector3(0, {court_height + 1}, -21)\ncollision_layer = 0\ncollision_mask = 2\n')
node("Range", "CollisionShape3D", "TempleGate", 'shape = SubResource("gate_range")\n')

for side, x, rotation in [("West", -15, 90), ("East", 15, -90)]:
    for index, z in enumerate([-10, -2, 6, 25, 33]):
        kind = ["townhouse", "inn", "cottage"][index % 3]
        model(side + "House" + str(index), kind, x, z, rotation, (5.2, 4, 4.4))
        box(side + "Path" + str(index), f"{x / 2}, 0.025, {z}", "12, 0.05, 2", collision=True)
    for index, z in enumerate([-12, 1, 24, 33]):
        model(side + "OuterHouse" + str(index), "cottage" if index % 2 else "townhouse", x * 1.75, z, rotation, (5.2, 4, 4.4))
for index, (x, z) in enumerate([(-6.5, 4.5), (6.5, 4.5), (-8, -6.5), (8, -6.5)]):
    model("Market" + str(index), "market_stall", x, z, collision=(2.6, 1.8, 1.6))
for index, (x, z) in enumerate([(-8, 0), (8, 0), (-7, -12), (7, -12), (-8, 22), (8, 22), (-23, 8), (23, 8), (-23, 20), (23, 20),(-23,-20),(23,-20)]):
    model("Tree" + str(index), "cypress", x, z, collision=(1.2, 2, 1.2))
for index, (x, z) in enumerate([(-11, -5), (11, -5), (-10, 8), (10, 8), (-23, -23), (23, -23)]):
    model("Broadleaf" + str(index), "broadleaf_tree", x, z, collision=(0.8, 2, 0.8))
for index, (x, z) in enumerate([(-27, -27), (27, -27), (-27, 27), (27, 27)]):
    model("Palm" + str(index), "coconut_palm", x, z, rotation=index * 71, collision=(1.2, 5.2, 1.2))
for index, (x, z) in enumerate([(-4, -1), (4, -1), (-5.5, -8), (5.5, -8), (-8, 7), (8, 7)]):
    model("Flowers" + str(index), "stone_planter", x, z, collision=(1.5, 0.5, 1.5))
for index, (x, z) in enumerate([(-4.5, 8), (4.5, 8), (-5, -9), (5, -9), (-8, -16), (8, -16), (-4.5, 19), (4.5, 19), (-4.5, 29), (4.5, 29), (-22, 8), (22, 8), (-22, 20), (22, 20)]):
    lamp_y = court_height if z <= -15.6 and abs(x) < 11 else 0
    model("Lamp" + str(index), "street_lamp", x, z, collision=(0.35, 2.8, 0.35), y=lamp_y)
    node("Light", "OmniLight3D", "Lamp" + str(index), 'position = Vector3(0.48, 2.9, 0)\nlight_color = Color(1, 0.62, 0.28, 1)\nlight_energy = 0.0\nomni_range = 6.5\n')
    nodes[-1] = nodes[-1].replace('type="OmniLight3D"', 'type="OmniLight3D" groups=["city_lamps"]')

node("Player", None, ".", 'position = Vector3(0, 0.05, 7)\ncamera = NodePath("../CameraRig/Camera3D")\n', "player")
nodes[-1] = nodes[-1].replace('parent="." instance=', 'parent="." node_paths=PackedStringArray("camera") instance=')
node("Interface", "CanvasLayer")
node("HUD", "Control", "Interface", 'layout_mode = 3\nanchors_preset = 15\nanchor_right = 1.0\nanchor_bottom = 1.0\ngrow_horizontal = 2\ngrow_vertical = 2\nmouse_filter = 2\n')
node("TitlePanel", "PanelContainer", "Interface/HUD", 'offset_left = 28.0\noffset_top = 24.0\noffset_right = 340.0\nmouse_filter = 2\ntheme_override_styles/panel = SubResource("panel")\n')
node("Labels", "VBoxContainer", "Interface/HUD/TitlePanel", 'layout_mode = 2\nmouse_filter = 2\n')
node("Title", "Label", "Interface/HUD/TitlePanel/Labels", 'layout_mode = 2\ntheme_override_font_sizes/font_size = 28\ntext = "V A N I T A S"\n')
node("Subtitle", "Label", "Interface/HUD/TitlePanel/Labels", 'layout_mode = 2\ntheme_override_colors/font_color = Color(0.87, 0.77, 0.56, 1)\ntext = "Thành phố Bình Minh · Quảng trường"\n')
for name, top, text, size in [("Clock", 30, "16:00 · Ngày / đêm", 22), ("RollStatus", 64, "Space · Lăn né sẵn sàng", 15)]:
    node(name, "Label", "Interface/HUD", f'anchor_left = 1.0\nanchor_right = 1.0\noffset_left = -330.0\noffset_right = -28.0\noffset_top = {top}.0\noffset_bottom = {top + 30}.0\nmouse_filter = 2\ntheme_override_colors/font_color = Color(0.95, 0.85, 0.64, 1)\ntheme_override_colors/font_shadow_color = Color(0, 0, 0, 1)\ntheme_override_constants/shadow_offset_y = 2\ntheme_override_font_sizes/font_size = {size}\ntext = "{text}"\nhorizontal_alignment = 2\n')
node("Controls", "PanelContainer", "Interface/HUD", 'anchor_left = 0.5\nanchor_top = 1.0\nanchor_right = 0.5\nanchor_bottom = 1.0\noffset_left = -365.0\noffset_top = -92.0\noffset_right = 365.0\noffset_bottom = -24.0\nmouse_filter = 2\ntheme_override_styles/panel = SubResource("panel")\n')
node("Hint", "Label", "Interface/HUD/Controls", 'layout_mode = 2\ntext = "WASD: đi · Shift: chạy · J: nhảy · Space: lăn · Chuột trái: chém\\nE: vào đền · N: đổi buổi · P: dừng giờ · R: về quảng trường · Esc: thoát"\nhorizontal_alignment = 1\n')
node("GateHint", "Label", "Interface/HUD", 'visible = false\nanchor_left = 0.5\nanchor_right = 0.5\nanchor_top = 1.0\nanchor_bottom = 1.0\noffset_left = -300.0\noffset_right = 300.0\noffset_top = -138.0\noffset_bottom = -102.0\ntheme_override_font_sizes/font_size = 20\ntheme_override_colors/font_color = Color(1, 0.83, 0.48, 1)\ntext = "E · Vào Đền Tro"\nhorizontal_alignment = 1\nmouse_filter = 2\n')

body = "\n".join(resources) + "\n" + "\n".join(nodes)
steps = body.count("[ext_resource ") + body.count("[sub_resource ") + 1
(ROOT / "scenes" / "city.tscn").write_text(f"[gd_scene load_steps={steps} format=3]\n\n" + body.rstrip() + "\n")
print("City scene written:", len(nodes), "nodes")
