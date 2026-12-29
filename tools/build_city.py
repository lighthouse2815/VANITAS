"""Build the city's reusable Blender models.

blender --background --factory-startup --python-exit-code 1 --python tools/build_city.py
"""

from math import acos, atan2, cos, hypot, pi, sin
from pathlib import Path
import random
import sys

import bpy
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets" / "models" / "city"
OUTPUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)


def surface(name, color, metal=0.0, roughness=0.82):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    return mat


stone = surface("CityStone", (0.54, 0.57, 0.62), roughness=0.7)
limestone_trim = surface("LimestoneTrim", (0.68, 0.67, 0.61), roughness=0.66)
plaster = surface("WarmPlaster", (0.72, 0.69, 0.59), roughness=0.82)
wood = surface("DarkTimber", (0.105, 0.095, 0.08), roughness=0.72)
roof = surface("BlueSlate", (0.075, 0.16, 0.29), roughness=0.62)
glass = surface("WindowGlow", (0.95, 0.62, 0.3), roughness=0.32)
iron = surface("Iron", (0.09, 0.12, 0.16), 0.58, roughness=0.42)
brass = surface("AgedBrass", (0.58, 0.37, 0.13), 0.62, roughness=0.38)
red = surface("CanvasRed", (0.26, 0.058, 0.062), roughness=0.9)
cream = surface("CanvasCream", (0.74, 0.65, 0.49), roughness=0.9)
leaves_dark = surface("FoliageDark", (0.055, 0.105, 0.075), roughness=0.78)
leaves = surface("Leaves", (0.105, 0.205, 0.13), roughness=0.72)
leaves_light = surface("FoliageLight", (0.22, 0.31, 0.18), roughness=0.68)
produce = surface("Produce", (0.48, 0.14, 0.075), roughness=0.72)
soil = surface("Soil", (0.13, 0.09, 0.055), roughness=0.95)
flower_cream = surface("FlowerCream", (0.80, 0.72, 0.54), roughness=0.78)
flower_rose = surface("FlowerRose", (0.62, 0.37, 0.30), roughness=0.78)


def cube(name, location, size, mat, bevel=0.025, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler = rotation
    obj.data.materials.append(mat)
    if bevel:
        mod = obj.modifiers.new("Soft edges", "BEVEL")
        mod.width = min(bevel, min(size) * 0.25)
        mod.segments = 1
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


def cylinder(name, location, radius, height, mat, vertices=16, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices, radius=radius, depth=height, location=location, rotation=rotation
    )
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def geometry(name, vertices, faces, mat, smooth=False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    if smooth:
        for poly in mesh.polygons:
            poly.use_smooth = True
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def lathe(name, profile, mat, segments=24, smooth=False):
    """Revolve a CCW (radius, z) profile around the Z axis with outward normals."""
    vertices = []
    rings = []
    for r, z in profile:
        if r <= 1e-4:
            idx = len(vertices)
            vertices.append((0.0, 0.0, z))
            rings.append([idx])
        else:
            ring = []
            for seg in range(segments):
                ang = 2.0 * pi * seg / segments
                ring.append(len(vertices))
                vertices.append((r * cos(ang), r * sin(ang), z))
            rings.append(ring)
    faces = []
    for k in range(len(rings) - 1):
        r0, r1 = rings[k], rings[k + 1]
        if len(r0) == 1 and len(r1) == 1:
            continue
        for seg in range(segments):
            nxt = (seg + 1) % segments
            if len(r0) == 1:
                faces.append((r0[0], r1[nxt], r1[seg]))
            elif len(r1) == 1:
                faces.append((r0[seg], r0[nxt], r1[0]))
            else:
                faces.append((r0[seg], r0[nxt], r1[nxt], r1[seg]))
    return geometry(name, vertices, faces, mat, smooth=smooth)


def foliage_puff(name, location, scale, mat, phase=0.0, subdivisions=2, jitter=0.15, taper=0.0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1.0, location=location)
    obj = bpy.context.object
    obj.name = name
    sx, sy, sz = scale
    for vert in obj.data.vertices:
        vx, vy, vz = vert.co
        bump = (
            sin(vx * 2.7 + phase) * cos(vy * 2.5 - phase * 0.7)
            + 0.55 * sin(vz * 3.1 + vx * 1.9 + phase * 1.3)
        )
        factor = 1.0 + jitter * bump
        width_taper = max(0.32, 1.0 - taper * vz)
        z_shape = 0.94 + 0.06 * vz
        vert.co = (
            vx * sx * factor * width_taper,
            vy * sy * factor * width_taper,
            vz * sz * factor * z_shape,
        )
    for poly in obj.data.polygons:
        poly.use_smooth = True
    obj.data.update()
    obj.data.materials.append(mat)
    return obj


def branch_between(name, p0, p1, r1, r2, mat, segments=8):
    dx, dy, dz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
    length = hypot(hypot(dx, dy), dz)
    mid = ((p0[0] + p1[0]) * 0.5, (p0[1] + p1[1]) * 0.5, (p0[2] + p1[2]) * 0.5)
    pitch = atan2(hypot(dx, dy), dz)
    yaw = atan2(dy, dx)
    bpy.ops.mesh.primitive_cone_add(
        vertices=segments,
        radius1=r1,
        radius2=r2,
        depth=length,
        location=mid,
        rotation=(0, pitch, yaw),
    )
    obj = bpy.context.object
    obj.name = name
    for poly in obj.data.polygons:
        poly.use_smooth = True
    obj.data.materials.append(mat)
    return obj


def leaf_blade(name, start, direction, length, width, mat, droop=0.0):
    dx, dy, dz = direction
    magnitude = max(1e-5, hypot(hypot(dx, dy), dz))
    dx, dy, dz = dx / magnitude, dy / magnitude, dz / magnitude
    side = (-dy, dx, 0.0)
    side_mag = max(1e-5, hypot(side[0], side[1]))
    side = (side[0] / side_mag, side[1] / side_mag, 0.0)
    sx, sy, sz = start
    mid = (sx + dx * length * 0.5, sy + dy * length * 0.5, sz + dz * length * 0.5 - droop * length * 0.18)
    tip = (sx + dx * length, sy + dy * length, sz + dz * length - droop * length)
    half = width * 0.5
    left = (mid[0] + side[0] * half, mid[1] + side[1] * half, mid[2] - half * 0.12)
    right = (mid[0] - side[0] * half, mid[1] - side[1] * half, mid[2] - half * 0.12)
    # Raised center vein and folded sides make each blade catch light as a small 3D form.
    ridge = (mid[0], mid[1], mid[2] + half * 0.18)
    normal = (side[0] * 0.018, side[1] * 0.018, 0.018)
    front = [(sx, sy, sz), left, ridge, right, tip]
    back = [(x - normal[0], y - normal[1], z - normal[2]) for x, y, z in front]
    vertices = front + back
    faces = [(0, 1, 2), (0, 2, 3), (1, 4, 2), (2, 4, 3),
             (5, 7, 6), (5, 8, 7), (6, 9, 7), (7, 9, 8),
             (0, 5, 6, 1), (1, 6, 7, 2), (2, 7, 8, 3), (3, 8, 9, 4)]
    return geometry(name, vertices, faces, mat)


def brace_xz(name, p0, p1, y, thickness, depth, mat):
    dx, dz = p1[0] - p0[0], p1[1] - p0[1]
    length = hypot(dx, dz)
    mid = ((p0[0] + p1[0]) * 0.5, y, (p0[1] + p1[1]) * 0.5)
    return cube(name, mid, (length, depth, thickness), mat, bevel=0.012, rotation=(0, -atan2(dz, dx), 0))


def brace_yz(name, x, p0, p1, thickness, depth, mat):
    dy, dz = p1[0] - p0[0], p1[1] - p0[1]
    length = hypot(dy, dz)
    mid = (x, (p0[0] + p1[0]) * 0.5, (p0[1] + p1[1]) * 0.5)
    return cube(name, mid, (depth, length, thickness), mat, bevel=0.012, rotation=(atan2(dz, dy), 0, 0))


def arch_params(half_w, arch_h):
    cx = (half_w * half_w - arch_h * arch_h) / (2.0 * half_w)
    r_in = half_w - cx
    return cx, r_in


def pointed_arch(name, x, y_front, y_back, z_spring, half_w, arch_h, thickness, mat, segs=8):
    cx, r_in = arch_params(half_w, arch_h)
    r_out = r_in + thickness
    a_in_max = atan2(arch_h, -cx)
    a_out_max = acos(max(-1.0, min(1.0, -cx / r_out)))
    vertices = []
    faces = []
    for side in (1, -1):
        base = len(vertices)
        for i in range(segs + 1):
            t = i / segs
            ai = t * a_in_max
            ao = t * a_out_max
            ix = x + side * (cx + r_in * cos(ai))
            iz = z_spring + r_in * sin(ai)
            ox = x + side * (cx + r_out * cos(ao))
            oz = z_spring + r_out * sin(ao)
            vertices.extend([
                (ix, y_front, iz),
                (ox, y_front, oz),
                (ix, y_back, iz),
                (ox, y_back, oz),
            ])
        for i in range(segs):
            a = base + i * 4
            b = a + 4
            if side == 1:
                faces.append((a, a + 1, b + 1, b))
                faces.append((a + 2, b + 2, b + 3, a + 3))
                faces.append((a + 1, a + 3, b + 3, b + 1))
                faces.append((a, b, b + 2, a + 2))
            else:
                faces.append((a, b, b + 1, a + 1))
                faces.append((a + 2, a + 3, b + 3, b + 2))
                faces.append((a + 1, b + 1, b + 3, a + 3))
                faces.append((a, a + 2, b + 2, b))
        if side == 1:
            faces.append((base, base + 2, base + 3, base + 1))
        else:
            faces.append((base, base + 1, base + 3, base + 2))
    return geometry(name, vertices, faces, mat)


def pointed_panel(name, x, y_front, y_back, z_spring, half_w, arch_h, mat, segs=8):
    cx, r_in = arch_params(half_w, arch_h)
    a_max = atan2(arch_h, -cx)
    ring_xz = []
    for i in range(segs + 1):
        a = (i / segs) * a_max
        ring_xz.append((x + cx + r_in * cos(a), z_spring + r_in * sin(a)))
    for i in range(segs - 1, -1, -1):
        a = (i / segs) * a_max
        ring_xz.append((x - (cx + r_in * cos(a)), z_spring + r_in * sin(a)))
    n = len(ring_xz)
    vertices = [(x, y_front, z_spring), (x, y_back, z_spring)]
    for px, pz in ring_xz:
        vertices.append((px, y_front, pz))
    for px, pz in ring_xz:
        vertices.append((px, y_back, pz))
    f_start = 2
    b_start = 2 + n
    faces = []
    for k in range(n - 1):
        faces.append((0, f_start + k, f_start + k + 1))
        faces.append((1, b_start + k + 1, b_start + k))
        faces.append((f_start + k, b_start + k, b_start + k + 1, f_start + k + 1))
    faces.append((f_start + n - 1, b_start + n - 1, b_start, f_start))
    return geometry(name, vertices, faces, mat)


def extruded_front_poly(name, cx, y_front, thickness, outline_xz, faces_front_idx, mat):
    """Extrude a CCW (x, z) polygon along Y from y_front - thickness/2 to +thickness/2."""
    y0 = y_front - thickness * 0.5
    y1 = y_front + thickness * 0.5
    n = len(outline_xz)
    vertices = [(px, y0, pz) for px, pz in outline_xz] + [(px, y1, pz) for px, pz in outline_xz]
    faces = [tuple(f) for f in faces_front_idx]
    faces.extend(tuple(n + idx for idx in reversed(f)) for f in faces_front_idx)
    for k in range(n):
        nxt = (k + 1) % n
        faces.append((k, n + k, n + nxt, nxt))
    return geometry(name, vertices, faces, mat)


def scalloped_valance(name, x, y_front, z_top, width, straight_h, drop, mat, thickness=0.04, segs=6):
    hw = width * 0.5
    z_mid = z_top - straight_h
    outline = [(x + hw, z_top), (x - hw, z_top), (x - hw, z_mid)]
    for i in range(1, segs):
        ang = pi + pi * (i / segs)
        outline.append((x + hw * cos(ang), z_mid + drop * sin(ang)))
    outline.append((x + hw, z_mid))
    # Convex polygon around midpoint of straight top/bottom
    tris = [(0, k, k + 1) for k in range(1, len(outline) - 1)]
    return extruded_front_poly(name, x, y_front, thickness, outline, tris, mat)


def banner_mesh(name, x, y_front, z_top, width, body_h, notch_h, mat, thickness=0.045):
    hw = width * 0.5
    z_bot = z_top - body_h
    z_notch = z_bot + notch_h
    outline = [
        (x + hw, z_top),        # 0 TR
        (x, z_top),             # 1 M_top
        (x - hw, z_top),        # 2 TL
        (x - hw, z_bot),        # 3 BL
        (x, z_notch),           # 4 M_bot
        (x + hw, z_bot),        # 5 BR
    ]
    quads = [(1, 2, 3, 4), (0, 1, 4, 5)]
    return extruded_front_poly(name, x, y_front, thickness, outline, quads, mat)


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
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUTPUT / (name + ".glb")),
        export_format="GLB",
        use_selection=True,
        use_active_scene=True,
        export_yup=True,
        export_cameras=False,
        export_lights=False,
    )
    print("CITY_ASSET:", name)


def window(x, z, width=0.9, y=-2.03, height=1.14, shutters=False, flowerbox=False, sill_mat=None):
    frame_mat = wood
    ledge_mat = sill_mat if sill_mat is not None else limestone_trim
    # Dark reveal is set into the wall; pane and timber muntins project toward the street.
    cube("Window reveal", (x, y + 0.035, z), (width + 0.16, 0.045, height + 0.18), wood, 0.01)
    cube("WindowGlow", (x, y - 0.035, z), (width, 0.035, height), glass, 0)
    cube("Mullion", (x, y - 0.085, z), (0.075, 0.1, height + 0.06), wood, 0)
    cube("Transom", (x, y - 0.085, z + height * 0.08), (width, 0.1, 0.07), wood, 0)
    jamb_w = 0.14
    for side in (-1, 1):
        cube("Limestone window jamb", (x + side * (width * 0.5 + 0.085), y - 0.075, z), (jamb_w, 0.22, height + 0.28), ledge_mat, 0.018)
        cube("Window capital", (x + side * (width * 0.5 + 0.085), y - 0.09, z + height * 0.5 + 0.16), (jamb_w + 0.06, 0.28, 0.11), ledge_mat, 0.016)
    cube("Window head", (x, y - 0.09, z + height * 0.5 + 0.17), (width + 0.38, 0.28, 0.14), ledge_mat, 0.018)
    sill_z = z - height * 0.5 - 0.12
    cube("Sill", (x, y - 0.13, sill_z), (width + 0.4, 0.38, 0.16), ledge_mat, 0.022)
    for sx in (-1, 1):
        cube("Sill corbel", (x + sx * (width * 0.36), y - 0.12, sill_z - 0.12), (0.16, 0.25, 0.16), ledge_mat, 0.012)
    if shutters:
        sh_w = width * 0.36
        for side in (-1, 1):
            sh_x = x + side * (width * 0.5 + 0.09 + sh_w * 0.45)
            sh_y = y - 0.085
            rot = (0, 0, side * 0.24)
            cube("Shutter", (sh_x, sh_y, z), (sh_w, 0.045, height + 0.08), frame_mat, 0.01, rotation=rot)
            for bz in (z - height * 0.3, z + height * 0.3):
                cube("Shutter batten", (sh_x, sh_y - 0.025, bz), (sh_w * 0.88, 0.025, 0.075), frame_mat, 0, rotation=rot)
    if flowerbox:
        box_z = sill_z + 0.12
        cube("Flowerbox", (x, y - 0.18, box_z), (width + 0.08, 0.22, 0.16), wood, 0.012)
        for fi, fx in enumerate((-0.28, 0.0, 0.28)):
            foliage_puff(
                "Box foliage",
                (x + fx, y - 0.2, box_z + 0.11),
                (0.16, 0.13, 0.11),
                leaves_dark if fi == 1 else leaves,
                phase=fi * 1.4,
                subdivisions=1,
                jitter=0.14,
            )
        for bi, (bx, bz, bmat) in enumerate([(-0.24, 0.18, flower_cream), (0.04, 0.2, flower_cream), (0.26, 0.17, flower_rose)]):
            foliage_puff("Box blossom", (x + bx, y - 0.26, box_z + bz), (0.048, 0.045, 0.042), bmat, phase=bi, subdivisions=1, jitter=0.06)


def side_window(side, y, z, width=0.72, height=0.88):
    x = side * 2.53
    cube("Side frame", (x, y, z), (0.1, width + 0.16, height + 0.16), wood, 0.015)
    cube("WindowGlow", (x + side * 0.06, y, z), (0.04, width, height), glass, 0)
    cube("Side mullion", (x + side * 0.085, y, z), (0.05, 0.055, height + 0.04), wood, 0)
    cube("Side transom", (x + side * 0.085, y, z + 0.06), (0.05, width, 0.055), wood, 0)
    cube("Side sill", (x + side * 0.1, y, z - height * 0.5 - 0.1), (0.24, width + 0.24, 0.1), limestone_trim, 0.015)
    for dy in (-1, 1):
        sh_y = y + dy * (width * 0.5 + 0.24)
        cube("Side shutter", (x + side * 0.08, sh_y, z), (0.045, width * 0.4, height + 0.06), wood, 0.01, rotation=(0, 0, -side * dy * 0.2))


def _wants_terraced_kit():
    if "--" not in sys.argv:
        return False
    return "--terraced-kit" in sys.argv[sys.argv.index("--") + 1:]


def _wants_broadleaf():
    if "--" not in sys.argv:
        return False
    return "--broadleaf" in sys.argv[sys.argv.index("--") + 1:]


def _wants_foliage_kit():
    if "--" not in sys.argv:
        return False
    return "--foliage-kit" in sys.argv[sys.argv.index("--") + 1:]


def _hash01(seed):
    val = sin(seed * 12.9898 + 78.233) * 43758.5453123
    return val - int(val) if val >= 0 else val - (int(val) - 1)


def _set_mesh_color(obj, rgba, attr_name="Col"):
    mesh = obj.data
    layer = mesh.color_attributes.get(attr_name)
    if layer is None:
        layer = mesh.color_attributes.new(name=attr_name, type="BYTE_COLOR", domain="CORNER")
    count = len(layer.data)
    if count:
        layer.data.foreach_set("color", list(rgba) * count)


def _vertex_color_surface(name, color, roughness=0.58, metal=0.0, attr_name="Col"):
    mat = surface(name, color, metal=metal, roughness=roughness)
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    shader = nodes.get("Principled BSDF")
    vcol = nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = attr_name
    mix = nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.clamp_result = True
    fac_in = next(s for s in mix.inputs if s.name == "Factor" and s.type == "VALUE")
    a_in = next(s for s in mix.inputs if s.name == "A" and s.type == "RGBA")
    b_in = next(s for s in mix.inputs if s.name == "B" and s.type == "RGBA")
    out_sock = next(s for s in mix.outputs if s.name == "Result" and s.type == "RGBA")
    fac_in.default_value = 1.0
    a_in.default_value = (*color, 1.0)
    links.new(vcol.outputs["Color"], b_in)
    links.new(out_sock, shader.inputs["Base Color"])
    return mat


def _local_xf(origin, yaw, local_pos, local_rot=(0.0, 0.0, 0.0)):
    rot_z = Matrix.Rotation(yaw, 3, "Z")
    world_pos = Vector(origin) + rot_z @ Vector(local_pos)
    world_euler = (rot_z @ Euler(local_rot, "XYZ").to_matrix()).to_euler("XYZ")
    return tuple(world_pos), tuple(world_euler)


def _box_local(origin, yaw, name, local_pos, size, mat, bevel=0.015, local_rot=(0.0, 0.0, 0.0)):
    pos, rot = _local_xf(origin, yaw, local_pos, local_rot)
    return cube(name, pos, size, mat, bevel=bevel, rotation=rot)


def _cyl_local(origin, yaw, name, local_pos, radius, height, mat, vertices=12, local_rot=(0.0, 0.0, 0.0)):
    pos, rot = _local_xf(origin, yaw, local_pos, local_rot)
    return cylinder(name, pos, radius, height, mat, vertices=vertices, rotation=rot)


def _cone_local(origin, yaw, name, local_pos, r1, r2, height, mat, vertices=10, local_rot=(0.0, 0.0, 0.0)):
    pos, rot = _local_xf(origin, yaw, local_pos, local_rot)
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices, radius1=r1, radius2=r2, depth=height, location=pos, rotation=rot
    )
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def _ring_mesh(name, center, major_r, minor_r, mat, major_segs=14, minor_segs=6, rotation=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=major_r,
        minor_radius=minor_r,
        major_segments=major_segs,
        minor_segments=minor_segs,
        location=center,
        rotation=rotation,
    )
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def _tube_path(name, points, radius, mat, segments=8, closed=False, smooth=True, cap_ends=True):
    pts = [Vector(p) for p in points]
    count = len(pts)
    if count < 2:
        return None
    radii = radius if isinstance(radius, (list, tuple)) else [radius] * count
    tangents = []
    for i in range(count):
        if closed:
            t = pts[(i + 1) % count] - pts[(i - 1) % count]
        elif i == 0:
            t = pts[1] - pts[0]
        elif i == count - 1:
            t = pts[-1] - pts[-2]
        else:
            t = pts[i + 1] - pts[i - 1]
        if t.length < 1e-6:
            t = Vector((0.0, 0.0, 1.0))
        tangents.append(t.normalized())
    ref = Vector((0.0, 1.0, 0.0))
    if abs(tangents[0].dot(ref)) > 0.9:
        ref = Vector((1.0, 0.0, 0.0))
    normal = (ref - tangents[0] * ref.dot(tangents[0])).normalized()
    vertices = []
    rings = []
    for i in range(count):
        t = tangents[i]
        normal = normal - t * normal.dot(t)
        if normal.length < 1e-6:
            fallback = Vector((1.0, 0.0, 0.0)) if abs(t.x) < 0.8 else Vector((0.0, 1.0, 0.0))
            normal = (fallback - t * fallback.dot(t)).normalized()
        else:
            normal.normalize()
        binormal = t.cross(normal).normalized()
        ring = []
        r = radii[i]
        for s in range(segments):
            ang = 2.0 * pi * s / segments
            offset = (normal * cos(ang) + binormal * sin(ang)) * r
            ring.append(len(vertices))
            vertices.append(tuple(pts[i] + offset))
        rings.append(ring)
    faces = []
    spans = count if closed else count - 1
    for i in range(spans):
        r0 = rings[i]
        r1 = rings[(i + 1) % count]
        for s in range(segments):
            nxt = (s + 1) % segments
            faces.append((r0[s], r0[nxt], r1[nxt], r1[s]))
    if not closed and cap_ends:
        faces.append(tuple(reversed(rings[0])))
        faces.append(tuple(rings[-1]))
    return geometry(name, vertices, faces, mat, smooth=smooth)


def _strut_between(name, p0, p1, radius, mat, segments=8):
    return _tube_path(name, [p0, p1], radius, mat, segments=segments, smooth=False, cap_ends=True)


def _bar_between(name, p0, p1, thickness_y, thickness_perp, mat, bevel=0.0):
    v0 = Vector(p0)
    v1 = Vector(p1)
    delta = v1 - v0
    length = delta.length
    if length < 1e-5:
        return None
    mid = (v0 + v1) * 0.5
    yaw = atan2(delta.y, delta.x)
    horiz = hypot(delta.x, delta.y)
    pitch = -atan2(delta.z, horiz)
    return cube(
        name,
        tuple(mid),
        (length, thickness_y, thickness_perp),
        mat,
        bevel=bevel,
        rotation=(0.0, pitch, yaw),
    )


def _semicircle_panel_local(origin, yaw, name, cx, z_spring, y_front, y_back, radius, mat, segs=12):
    rot_z = Matrix.Rotation(yaw, 3, "Z")
    base = Vector(origin)

    def pt(lx, ly, lz):
        return tuple(base + rot_z @ Vector((lx, ly, lz)))

    verts = [pt(cx, y_front, z_spring), pt(cx, y_back, z_spring)]
    ring_xz = [
        (cx + radius * cos(pi * i / segs), z_spring + radius * sin(pi * i / segs))
        for i in range(segs + 1)
    ]
    for px, pz in ring_xz:
        verts.append(pt(px, y_front, pz))
    for px, pz in ring_xz:
        verts.append(pt(px, y_back, pz))
    n = len(ring_xz)
    f0 = 2
    b0 = 2 + n
    faces = []
    for k in range(n - 1):
        faces.append((0, f0 + k, f0 + k + 1))
        faces.append((1, b0 + k + 1, b0 + k))
        faces.append((f0 + k, b0 + k, b0 + k + 1, f0 + k + 1))
    faces.append((f0 + n - 1, b0 + n - 1, b0, f0))
    return geometry(name, verts, faces, mat)


def _wedge_voussoir_local(origin, yaw, name, cx, z_center, y_front, y_back, r_in, r_out, a0, a1, mat):
    """Build a radial arch wedge facing -Y outward in local coords."""
    rot_z = Matrix.Rotation(yaw, 3, "Z")
    base = Vector(origin)

    def pt(lx, ly, lz):
        return tuple(base + rot_z @ Vector((lx, ly, lz)))

    c0, s0 = cos(a0), sin(a0)
    c1, s1 = cos(a1), sin(a1)
    # 0..3 front (-Y), 4..7 back (+Y)
    verts = [
        pt(cx + r_in * c0, y_front, z_center + r_in * s0),
        pt(cx + r_out * c0, y_front, z_center + r_out * s0),
        pt(cx + r_out * c1, y_front, z_center + r_out * s1),
        pt(cx + r_in * c1, y_front, z_center + r_in * s1),
        pt(cx + r_in * c0, y_back, z_center + r_in * s0),
        pt(cx + r_out * c0, y_back, z_center + r_out * s0),
        pt(cx + r_out * c1, y_back, z_center + r_out * s1),
        pt(cx + r_in * c1, y_back, z_center + r_in * s1),
    ]
    faces = [
        (0, 1, 2, 3),  # front (-Y)
        (4, 7, 6, 5),  # back (+Y)
        (0, 4, 5, 1),  # bottom radial edge
        (1, 5, 6, 2),  # outer curve
        (2, 6, 7, 3),  # top radial edge
        (3, 7, 4, 0),  # inner intrados
    ]
    return geometry(name, verts, faces, mat)


def _wedge_voussoir_x(name, x_in, x_out, z_center, r_in, r_out, a0, a1, mat):
    """Build a bridge arch voussoir in the YZ plane with outward radial seams."""
    c0, s0 = cos(a0), sin(a0)
    c1, s1 = cos(a1), sin(a1)
    # 0..3 at x_in, 4..7 at x_out; ensure outward normals when x_out > x_in or < x_in
    verts = [
        (x_in, r_in * c0, z_center + r_in * s0),
        (x_in, r_out * c0, z_center + r_out * s0),
        (x_in, r_out * c1, z_center + r_out * s1),
        (x_in, r_in * c1, z_center + r_in * s1),
        (x_out, r_in * c0, z_center + r_in * s0),
        (x_out, r_out * c0, z_center + r_out * s0),
        (x_out, r_out * c1, z_center + r_out * s1),
        (x_out, r_in * c1, z_center + r_in * s1),
    ]
    if x_out > x_in:
        faces = [
            (0, 1, 2, 3),
            (4, 7, 6, 5),
            (0, 4, 5, 1),
            (1, 5, 6, 2),
            (2, 6, 7, 3),
            (3, 7, 4, 0),
        ]
    else:
        faces = [
            (0, 3, 2, 1),
            (4, 5, 6, 7),
            (0, 1, 5, 4),
            (1, 2, 6, 5),
            (2, 3, 7, 6),
            (3, 0, 4, 7),
        ]
    return geometry(name, verts, faces, mat)


def _coursed_strip_local(
    origin, yaw, name, x_start, x_end, z_bot, z_top, y_face,
    rows, target_len, proud, mat, seed_base=0, bevel=0.014, gap=0.016
):
    """Lay running-bond beveled ashlar blocks flush against a -Y facing wall."""
    span = x_end - x_start
    row_h = (z_top - z_bot) / rows
    for r in range(rows):
        zc = z_bot + (r + 0.5) * row_h
        offset = (target_len * 0.48) if (r % 2 == 1) else 0.0
        x = x_start
        idx = 0
        while x < x_end - 0.02:
            step = target_len if idx > 0 or offset == 0.0 else (target_len - offset)
            if idx == 0 and offset > 0.0:
                step = max(0.18, offset)
            jitter = (_hash01(seed_base + r * 31 + idx * 7) - 0.5) * 0.14
            nx = min(x_end, x + max(0.20, step + jitter))
            if x_end - nx < 0.18:
                nx = x_end
            bw = (nx - x) - gap
            bh = row_h - gap
            if bw > 0.08 and bh > 0.06:
                depth = proud + 0.018 * _hash01(seed_base + r * 17 + idx * 13)
                xc = 0.5 * (x + nx)
                _box_local(
                    origin, yaw, name, (xc, y_face - depth * 0.45, zc),
                    (bw, depth, bh), mat, bevel=bevel,
                )
            x = nx
            idx += 1


def _sunburst_medallion(origin, yaw, name, local_pos, size, frame_mat, emblem_mat, depth=0.045):
    lx, ly, lz = local_pos
    _box_local(origin, yaw, f"{name} frame", (lx, ly - depth * 0.4, lz), (size, depth, size), frame_mat, bevel=0.012)
    _box_local(origin, yaw, f"{name} inset", (lx, ly - depth * 0.72, lz), (size * 0.78, depth * 0.45, size * 0.78), emblem_mat, bevel=0.006)
    _cyl_local(
        origin, yaw, f"{name} sun", (lx, ly - depth * 0.96, lz),
        size * 0.16, depth * 0.35, emblem_mat, vertices=10, local_rot=(pi * 0.5, 0.0, 0.0),
    )
    for k in range(8):
        ang = k * (pi * 0.25)
        rx = lx + cos(ang) * size * 0.27
        rz = lz + sin(ang) * size * 0.27
        _box_local(
            origin, yaw, f"{name} ray", (rx, ly - depth * 0.96, rz),
            (size * 0.15, depth * 0.28, size * 0.045), emblem_mat, bevel=0.0, local_rot=(0.0, -ang, 0.0),
        )


def _save_terraced_asset(name, output_dir):
    mesh_objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not mesh_objs:
        raise RuntimeError(f"Terraced scene '{name}' contains no mesh objects")
    has_col = any(o.data.color_attributes.get("Col") is not None for o in mesh_objs)
    if has_col:
        for obj in mesh_objs:
            if obj.data.color_attributes.get("Col") is None:
                _set_mesh_color(obj, (1.0, 1.0, 1.0, 1.0), "Col")
            names = [a.name for a in obj.data.color_attributes]
            idx = names.index("Col")
            obj.data.color_attributes.active_color_index = idx
            obj.data.color_attributes.render_color_index = idx
    bpy.ops.object.select_all(action="DESELECT")
    for obj in mesh_objs:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_objs[0]
    bpy.ops.object.join()
    joined = bpy.context.object
    joined.name = name
    bpy.context.scene.cursor.location = (0.0, 0.0, 0.0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    tris = sum(max(0, len(p.vertices) - 2) for p in joined.data.polygons)
    output_dir.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(output_dir / f"{name}.glb"),
        export_format="GLB",
        use_selection=True,
        use_active_scene=True,
        export_yup=True,
        export_cameras=False,
        export_lights=False,
    )
    print(f"TERRACED_ASSET: {name} tris={tris}")


def _build_terraced_materials():
    return {
        "stone": surface("TerraceStone", (0.62, 0.56, 0.46), roughness=0.80),
        "trim": surface("TerraceTrim", (0.74, 0.68, 0.57), roughness=0.68),
        "plaster": surface("TerracePlaster", (0.78, 0.72, 0.60), roughness=0.88),
        "roof": _vertex_color_surface("TerraceRoof", (0.20, 0.34, 0.27), roughness=0.58),
        "timber": surface("TerraceTimber", (0.16, 0.11, 0.075), roughness=0.74),
        "iron": surface("TerraceIron", (0.08, 0.085, 0.095), metal=0.72, roughness=0.40),
        "brass": surface("TerraceBrass", (0.68, 0.47, 0.18), metal=0.78, roughness=0.34),
        "flower": surface("TerraceFlower", (0.46, 0.19, 0.58), roughness=0.76),
        "glow": glass,
        "leaves": leaves,
        "leaves_dark": leaves_dark,
    }


def _terrace_pier(name, cx, cy, z_base, z_top, shaft_w, shaft_d, mats, emblem_faces=(), cap_overhang=0.055):
    """Build a square carved stone pier with optional sunburst medallions and ball finial."""
    finial_h = min(0.24, max(0.18, (z_top - z_base) * 0.20))
    neck_h = 0.035
    cap_h = 0.085
    plinth_h = 0.14
    shaft_bot = z_base + plinth_h
    cap_bot = z_top - finial_h - neck_h - cap_h
    shaft_h = max(0.22, cap_bot - shaft_bot)
    cap_w = shaft_w + cap_overhang * 2.0
    cap_d = shaft_d + cap_overhang * 2.0
    cube(f"{name} plinth", (cx, cy, z_base + plinth_h * 0.5), (shaft_w + 0.07, shaft_d + 0.07, plinth_h), mats["stone"], bevel=0.014)
    cube(f"{name} base molding", (cx, cy, shaft_bot + 0.015), (shaft_w + 0.04, shaft_d + 0.04, 0.035), mats["trim"], bevel=0.008)
    cube(f"{name} shaft", (cx, cy, shaft_bot + shaft_h * 0.5), (shaft_w, shaft_d, shaft_h), mats["stone"], bevel=0.014)
    cube(f"{name} cap lower", (cx, cy, cap_bot + 0.02), (cap_w - 0.03, cap_d - 0.03, 0.04), mats["trim"], bevel=0.008)
    cube(f"{name} cap", (cx, cy, cap_bot + cap_h * 0.55), (cap_w, cap_d, cap_h * 0.85), mats["trim"], bevel=0.014)
    collar_z = z_top - finial_h - neck_h * 0.5
    cylinder(f"{name} finial collar", (cx, cy, collar_z), min(shaft_w, shaft_d) * 0.30, neck_h, mats["brass"], vertices=10)
    # Turned stone ball finial whose tip sits strictly at z_top
    fz0 = z_top - finial_h
    r_ball = min(shaft_w, shaft_d) * 0.32
    prof = [
        (0.0, fz0),
        (r_ball * 0.68, fz0),
        (r_ball * 0.48, fz0 + finial_h * 0.16),
        (r_ball * 0.92, fz0 + finial_h * 0.38),
        (r_ball * 1.00, fz0 + finial_h * 0.58),
        (r_ball * 0.82, fz0 + finial_h * 0.78),
        (r_ball * 0.42, fz0 + finial_h * 0.92),
        (0.0, z_top),
    ]
    ball = lathe(f"{name} ball finial", prof, mats["trim"], segments=10, smooth=True)
    ball.location = (cx, cy, 0.0)
    emblem_z = shaft_bot + shaft_h * 0.52
    emblem_sz = min(shaft_w, shaft_d) * 0.62
    for face in emblem_faces:
        if face == "-Y":
            _sunburst_medallion((cx, cy, 0.0), 0.0, f"{name} sun", (0.0, -shaft_d * 0.5, emblem_z), emblem_sz, mats["trim"], mats["brass"], depth=0.024)
        elif face == "+Y":
            _sunburst_medallion((cx, cy, 0.0), pi, f"{name} sun", (0.0, -shaft_d * 0.5, emblem_z), emblem_sz, mats["trim"], mats["brass"], depth=0.024)
        elif face == "+X":
            _sunburst_medallion((cx, cy, 0.0), pi * 0.5, f"{name} sun", (0.0, -shaft_w * 0.5, emblem_z), emblem_sz, mats["trim"], mats["brass"], depth=0.024)
        elif face == "-X":
            _sunburst_medallion((cx, cy, 0.0), -pi * 0.5, f"{name} sun", (0.0, -shaft_w * 0.5, emblem_z), emblem_sz, mats["trim"], mats["brass"], depth=0.024)


def _cascading_vine(name, anchor, out_dir, side_dir, drop_len, width, mats, flower_count=5, seed=0):
    ax, ay, az = anchor
    ox, oy = out_dir
    sx, sy = side_dir
    mag_o = max(1e-5, hypot(ox, oy))
    ox, oy = ox / mag_o, oy / mag_o
    mag_s = max(1e-5, hypot(sx, sy))
    sx, sy = sx / mag_s, sy / mag_s
    puffs = max(4, int(drop_len / 0.24) + 2)
    for i in range(puffs):
        t = i / max(1, puffs - 1)
        sway = (_hash01(seed + i * 11) - 0.5) * width * (1.0 - t * 0.45)
        out_j = 0.06 + 0.12 * sin(pi * min(1.0, t * 0.85)) + 0.05 * _hash01(seed + i * 17)
        px = ax + ox * out_j + sx * sway
        py = ay + oy * out_j + sy * sway
        pz = az - t * drop_len
        r = (0.14 - 0.045 * t) * (0.85 + 0.35 * _hash01(seed + i * 23))
        fmat = mats["leaves_dark"] if i % 2 == 0 else mats["leaves"]
        foliage_puff(f"{name} leaf {i}", (px, py, pz), (r * 1.15, r * 1.15, r * 0.92), fmat, phase=seed + i * 1.3, subdivisions=1, jitter=0.18)
        if i < puffs - 1:
            leaf_blade(
                f"{name} tip {i}",
                (px + ox * r * 0.4, py + oy * r * 0.4, pz),
                (ox * 0.35 + sx * (0.45 if i % 2 else -0.45), oy * 0.35 + sy * (0.45 if i % 2 else -0.45), -0.85),
                0.24, 0.09, fmat, droop=0.22,
            )
    for k in range(flower_count):
        t = 0.10 + 0.72 * _hash01(seed + 100 + k * 19)
        sway = (_hash01(seed + 150 + k * 13) - 0.5) * width * (1.0 - t * 0.38)
        out_j = 0.15 + 0.10 * sin(pi * min(1.0, t * 0.85))
        px = ax + ox * out_j + sx * sway
        py = ay + oy * out_j + sy * sway
        pz = az - t * drop_len + 0.03
        fr = 0.072 + 0.024 * _hash01(seed + 200 + k * 7)
        foliage_puff(f"{name} bloom {k}", (px, py, pz), (fr * 1.1, fr * 1.1, fr * 0.92), mats["flower"], phase=seed + k * 0.9, subdivisions=0, jitter=0.14)


def _terrace_flowerbox(origin, yaw, name, local_pos, width, mats, seed=0):
    lx, ly, lz = local_pos
    _box_local(origin, yaw, f"{name} box", (lx, ly, lz), (width, 0.24, 0.18), mats["timber"], bevel=0.012)
    _box_local(origin, yaw, f"{name} rim", (lx, ly, lz + 0.08), (width + 0.04, 0.27, 0.04), mats["timber"], bevel=0.0)
    for side in (-1, 1):
        _box_local(origin, yaw, f"{name} bracket", (lx + side * width * 0.34, ly + 0.04, lz - 0.12), (0.04, 0.18, 0.10), mats["iron"], bevel=0.0)
    tufts = max(3, int(width / 0.25))
    for i in range(tufts):
        t = (i / max(1, tufts - 1)) - 0.5
        tx = lx + t * (width * 0.78)
        ty = ly - 0.02 + (_hash01(seed + i * 11) - 0.5) * 0.05
        fmat = mats["leaves_dark"] if i % 2 == 0 else mats["leaves"]
        pos, _ = _local_xf(origin, yaw, (tx, ty, lz + 0.15))
        foliage_puff(f"{name} foliage {i}", pos, (0.14, 0.12, 0.11), fmat, phase=seed + i * 1.7, subdivisions=1, jitter=0.16)
    blooms = max(4, int(width / 0.18))
    for b in range(blooms):
        t = (b / max(1, blooms - 1)) - 0.5
        bx = lx + t * (width * 0.80) + (_hash01(seed + 40 + b * 5) - 0.5) * 0.06
        by = ly - 0.10 - 0.04 * _hash01(seed + 60 + b * 9)
        bz = lz + 0.17 + 0.08 * _hash01(seed + 80 + b * 13)
        pos, _ = _local_xf(origin, yaw, (bx, by, bz))
        br = 0.064 + 0.022 * _hash01(seed + 90 + b * 7)
        foliage_puff(f"{name} flower {b}", pos, (br, br, br * 0.9), mats["flower"], phase=seed + b, subdivisions=0, jitter=0.12)


def _arched_window_local(
    origin, yaw, name, cx, z_sill, width, rect_h, mats,
    y_wall=0.0, shutters=True, flowerbox=True, seed=0
):
    arch_r = width * 0.5
    z_spring = z_sill + rect_h
    z_mid = z_sill + rect_h * 0.5
    # Deep recessed timber frame & warm glowing arched pane
    _box_local(origin, yaw, f"{name} recess", (cx, y_wall + 0.03, z_mid), (width + 0.12, 0.08, rect_h + 0.06), mats["timber"], bevel=0.0)
    _semicircle_panel_local(origin, yaw, f"{name} arch recess", cx, z_spring, y_wall - 0.01, y_wall + 0.07, arch_r + 0.05, mats["timber"], segs=10)
    _box_local(origin, yaw, f"{name} glass", (cx, y_wall - 0.025, z_mid), (width - 0.04, 0.04, rect_h + 0.02), mats["glow"], bevel=0.0)
    _semicircle_panel_local(origin, yaw, f"{name} arch glass", cx, z_spring, y_wall - 0.045, y_wall - 0.005, arch_r - 0.02, mats["glow"], segs=10)
    # Mullions, transom & radial arch muntins
    _box_local(origin, yaw, f"{name} mullion", (cx, y_wall - 0.06, z_sill + (rect_h + arch_r) * 0.5), (0.055, 0.055, rect_h + arch_r - 0.02), mats["timber"], bevel=0.0)
    for frac in (0.45, 0.96):
        _box_local(origin, yaw, f"{name} transom", (cx, y_wall - 0.06, z_sill + rect_h * frac), (width - 0.02, 0.055, 0.048), mats["timber"], bevel=0.0)
    for ang_deg in (42, 138):
        ang = ang_deg * pi / 180.0
        _box_local(
            origin, yaw, f"{name} spoke",
            (cx + cos(ang) * arch_r * 0.48, y_wall - 0.06, z_spring + sin(ang) * arch_r * 0.48),
            (arch_r * 0.94, 0.048, 0.036), mats["timber"], bevel=0.0, local_rot=(0.0, -ang, 0.0),
        )
    # Limestone jambs, sill, corbels & 7 radial beveled-look stone voussoirs
    for side in (-1, 1):
        _box_local(origin, yaw, f"{name} jamb", (cx + side * (arch_r + 0.065), y_wall - 0.075, z_mid), (0.13, 0.16, rect_h + 0.04), mats["trim"], bevel=0.012)
        _box_local(origin, yaw, f"{name} jamb cap", (cx + side * (arch_r + 0.075), y_wall - 0.09, z_spring + 0.01), (0.16, 0.20, 0.07), mats["trim"], bevel=0.0)
    _box_local(origin, yaw, f"{name} sill", (cx, y_wall - 0.115, z_sill - 0.055), (width + 0.34, 0.26, 0.11), mats["trim"], bevel=0.016)
    for side in (-1, 1):
        _box_local(origin, yaw, f"{name} corbel", (cx + side * (width * 0.38), y_wall - 0.09, z_sill - 0.14), (0.12, 0.18, 0.11), mats["trim"], bevel=0.0)
    n_vous = 7
    for i in range(n_vous):
        a0 = pi * i / n_vous + 0.025
        a1 = pi * (i + 1) / n_vous - 0.025
        is_key = (i == n_vous // 2)
        r_out = arch_r + (0.20 if is_key else 0.15)
        y_f = y_wall - (0.175 if is_key else 0.145)
        _wedge_voussoir_local(origin, yaw, f"{name} voussoir {i}", cx, z_spring, y_f, y_wall + 0.02, arch_r - 0.01, r_out, a0, a1, mats["trim"])
    if shutters:
        sh_w = width * 0.38
        for side in (-1, 1):
            sx = cx + side * (arch_r + 0.13 + sh_w * 0.44)
            sy = y_wall - 0.085
            srot = (0.0, 0.0, side * 0.24)
            _box_local(origin, yaw, f"{name} shutter", (sx, sy, z_mid + 0.03), (sh_w, 0.042, rect_h + 0.08), mats["timber"], bevel=0.0, local_rot=srot)
            for bz in (z_sill + rect_h * 0.24, z_sill + rect_h * 0.78):
                _box_local(origin, yaw, f"{name} batten", (sx, sy - 0.022, bz), (sh_w * 0.88, 0.024, 0.055), mats["timber"], bevel=0.0, local_rot=srot)
                _box_local(origin, yaw, f"{name} hinge", (sx - side * sh_w * 0.28, sy - 0.034, bz), (sh_w * 0.34, 0.018, 0.028), mats["iron"], bevel=0.0, local_rot=srot)
    if flowerbox:
        _terrace_flowerbox(origin, yaw, f"{name} fbox", (cx, y_wall - 0.18, z_sill + 0.04), width + 0.04, mats, seed=seed)


def _arched_door_local(origin, yaw, name, cx, z_bot, width, rect_h, mats, plaque=True, wall_lantern=False):
    arch_r = width * 0.5
    z_spring = z_bot + rect_h
    # Threshold slab flush at base
    _box_local(origin, yaw, f"{name} threshold", (cx, -0.14, z_bot + 0.03), (width + 0.36, 0.32, 0.06), mats["trim"], bevel=0.012)
    # Recessed paneled timber door + arched head
    _box_local(origin, yaw, f"{name} leaf", (cx, -0.02, z_bot + rect_h * 0.5), (width, 0.08, rect_h), mats["timber"], bevel=0.0)
    _semicircle_panel_local(origin, yaw, f"{name} arch leaf", cx, z_spring, -0.06, 0.02, arch_r, mats["timber"], segs=12)
    for dx in (-width * 0.24, width * 0.24):
        for dz_f in (0.28, 0.68):
            _box_local(origin, yaw, f"{name} panel", (cx + dx, -0.072, z_bot + rect_h * dz_f), (width * 0.36, 0.03, rect_h * 0.28), mats["timber"], bevel=0.008)
    _box_local(origin, yaw, f"{name} seam", (cx, -0.072, z_bot + rect_h * 0.5), (0.045, 0.035, rect_h), mats["timber"], bevel=0.0)
    # Forged iron strap hinges & brass ring handle
    for hz_f in (0.24, 0.66):
        _box_local(origin, yaw, f"{name} hinge", (cx - width * 0.30, -0.082, z_bot + rect_h * hz_f), (width * 0.34, 0.022, 0.045), mats["iron"], bevel=0.0)
    _cyl_local(origin, yaw, f"{name} escutcheon", (cx + width * 0.30, -0.085, z_bot + 1.02), 0.045, 0.025, mats["brass"], vertices=10, local_rot=(pi * 0.5, 0.0, 0.0))
    _box_local(origin, yaw, f"{name} handle", (cx + width * 0.30, -0.115, z_bot + 0.98), (0.04, 0.05, 0.09), mats["brass"], bevel=0.006)
    # Stone piers + 9 radial arch voussoirs + proud keystone
    for side in (-1, 1):
        px = cx + side * (arch_r + 0.11)
        _box_local(origin, yaw, f"{name} pier base", (px, -0.13, z_bot + 0.16), (0.28, 0.28, 0.32), mats["stone"], bevel=0.016)
        _box_local(origin, yaw, f"{name} pier", (px, -0.11, z_bot + 0.32 + (rect_h - 0.32) * 0.5), (0.22, 0.24, max(0.3, rect_h - 0.32)), mats["trim"], bevel=0.015)
        _box_local(origin, yaw, f"{name} impost", (px, -0.13, z_spring), (0.28, 0.28, 0.10), mats["trim"], bevel=0.012)
    n_vous = 9
    for i in range(n_vous):
        a0 = pi * i / n_vous + 0.02
        a1 = pi * (i + 1) / n_vous - 0.02
        is_key = (i == n_vous // 2)
        r_out = arch_r + (0.30 if is_key else 0.24)
        y_f = -0.26 if is_key else -0.22
        _wedge_voussoir_local(origin, yaw, f"{name} voussoir {i}", cx, z_spring, y_f, 0.04, arch_r - 0.01, r_out, a0, a1, mats["trim"])
    if plaque:
        _sunburst_medallion(origin, yaw, f"{name} crest", (cx, -0.12, z_spring + arch_r + 0.48), 0.46, mats["trim"], mats["brass"], depth=0.08)
    if wall_lantern:
        lx = cx + arch_r + 0.42
        lz = z_bot + 1.98
        _box_local(origin, yaw, f"{name} bracket plate", (lx, -0.04, lz), (0.10, 0.04, 0.28), mats["iron"], bevel=0.0)
        _box_local(origin, yaw, f"{name} bracket arm", (lx, -0.18, lz + 0.12), (0.045, 0.30, 0.045), mats["iron"], bevel=0.0)
        _box_local(origin, yaw, f"{name} lantern glass", (lx, -0.30, lz - 0.04), (0.15, 0.15, 0.22), mats["glow"], bevel=0.0)
        _cone_local(origin, yaw, f"{name} lantern cap", (lx, -0.30, lz + 0.11), 0.15, 0.03, 0.10, mats["iron"], vertices=4, local_rot=(0.0, 0.0, pi * 0.25))
        _cyl_local(origin, yaw, f"{name} lantern foot", (lx, -0.30, lz - 0.17), 0.10, 0.04, mats["iron"], vertices=4, local_rot=(0.0, 0.0, pi * 0.25))
        _cyl_local(origin, yaw, f"{name} lantern finial", (lx, -0.30, lz - 0.21), 0.025, 0.06, mats["brass"], vertices=6)


def _diamond_iron_panel(name, x0, y0, x1, y1, z_bot_fn, z_top_fn, bays, mats, frieze=True, brass_boss=True):
    """Build iron rails, diamond/X lattice and rings following arbitrary end heights."""
    def pt_at(t, z_frac, z_off=0.0):
        px = x0 + (x1 - x0) * t
        py = y0 + (y1 - y0) * t
        zb = z_bot_fn(t)
        zt = z_top_fn(t)
        return (px, py, zb + (zt - zb) * z_frac + z_off)

    span_dx = x1 - x0
    span_dy = y1 - y0
    yaw = atan2(span_dy, span_dx)
    segs = max(4, bays * 2)
    frieze_frac = 0.80 if frieze else 1.0
    for i in range(segs):
        t0, t1 = i / segs, (i + 1) / segs
        _bar_between(f"{name} top", pt_at(t0, 1.0), pt_at(t1, 1.0), 0.055, 0.042, mats["iron"])
        _bar_between(f"{name} bot", pt_at(t0, 0.0), pt_at(t1, 0.0), 0.048, 0.036, mats["iron"])
        if frieze:
            _bar_between(f"{name} mid", pt_at(t0, frieze_frac), pt_at(t1, frieze_frac), 0.040, 0.030, mats["iron"])
    for b in range(bays):
        tb0 = b / bays
        tb1 = (b + 1) / bays
        tm = 0.5 * (tb0 + tb1)
        p_bl = pt_at(tb0, 0.0)
        p_br = pt_at(tb1, 0.0)
        p_tl = pt_at(tb0, frieze_frac)
        p_tr = pt_at(tb1, frieze_frac)
        p_bm = pt_at(tm, 0.0)
        p_tm = pt_at(tm, frieze_frac)
        p_ml = pt_at(tb0, frieze_frac * 0.5)
        p_mr = pt_at(tb1, frieze_frac * 0.5)
        # Main diamond + X lattice bars
        _bar_between(f"{name} d1", p_bm, p_mr, 0.028, 0.024, mats["iron"])
        _bar_between(f"{name} d2", p_mr, p_tm, 0.028, 0.024, mats["iron"])
        _bar_between(f"{name} d3", p_tm, p_ml, 0.028, 0.024, mats["iron"])
        _bar_between(f"{name} d4", p_ml, p_bm, 0.028, 0.024, mats["iron"])
        _bar_between(f"{name} x1", p_bl, p_tr, 0.022, 0.020, mats["iron"])
        _bar_between(f"{name} x2", p_br, p_tl, 0.022, 0.020, mats["iron"])
        center = pt_at(tm, frieze_frac * 0.5)
        bay_len = hypot(span_dx, span_dy) / bays
        bay_h = (z_top_fn(tm) - z_bot_fn(tm)) * frieze_frac
        r_ring = min(bay_len, bay_h) * 0.24
        _ring_mesh(
            f"{name} ring", center, r_ring, 0.015, mats["iron"],
            major_segs=8, minor_segs=4, rotation=(pi * 0.5, 0.0, yaw),
        )
        if brass_boss:
            cylinder(f"{name} boss", center, r_ring * 0.34, 0.036, mats["brass"], vertices=8, rotation=(pi * 0.5, 0.0, yaw))
        if frieze:
            f_center = pt_at(tm, (frieze_frac + 1.0) * 0.5)
            f_h = (z_top_fn(tm) - z_bot_fn(tm)) * (1.0 - frieze_frac)
            _ring_mesh(
                f"{name} frieze ring", f_center, max(0.04, f_h * 0.42), 0.012, mats["iron"],
                major_segs=8, minor_segs=4, rotation=(pi * 0.5, 0.0, yaw),
            )
            _bar_between(f"{name} picket", pt_at(tb0, 0.0), pt_at(tb0, 1.0), 0.026, 0.026, mats["iron"])
    _bar_between(f"{name} end picket", pt_at(1.0, 0.0), pt_at(1.0, 1.0), 0.026, 0.026, mats["iron"])


def _build_canal_townhouse(mats):
    new_scene("canal_townhouse")
    wall_hx = 2.46
    wall_hy = 1.98
    plinth_h = 0.64
    mid_z = 3.00
    eave_z = 5.40
    ridge_z = 7.20
    gable_h = ridge_z - eave_z

    # Recessed plinth core + individually coursed cream stone blocks on all 4 sides
    cube("Plinth core", (0.0, 0.0, plinth_h * 0.5), (5.08, 4.28, plinth_h), mats["stone"], bevel=0.0)
    cube("Plinth cap", (0.0, 0.0, plinth_h + 0.04), (5.30, 4.50, 0.08), mats["trim"], bevel=0.016)
    _coursed_strip_local((0.0, 0.0, 0.0), 0.0, "Plinth stone F", -2.56, 2.56, 0.0, plinth_h, -2.14, 3, 0.68, 0.075, mats["stone"], seed_base=11)
    _coursed_strip_local((0.0, 0.0, 0.0), pi, "Plinth stone B", -2.56, 2.56, 0.0, plinth_h, -2.14, 3, 0.68, 0.075, mats["stone"], seed_base=23)
    _coursed_strip_local((0.0, 0.0, 0.0), pi * 0.5, "Plinth stone R", -2.16, 2.16, 0.0, plinth_h, -2.54, 3, 0.66, 0.075, mats["stone"], seed_base=37)
    _coursed_strip_local((0.0, 0.0, 0.0), -pi * 0.5, "Plinth stone L", -2.16, 2.16, 0.0, plinth_h, -2.54, 3, 0.66, 0.075, mats["stone"], seed_base=53)

    # Warm plaster inset wall body & gables
    cube("Plaster body", (0.0, 0.0, (plinth_h + eave_z) * 0.5), (wall_hx * 2.0, wall_hy * 2.0, eave_z - plinth_h), mats["plaster"], bevel=0.0)
    geometry(
        "Gable walls",
        [(-wall_hx, -wall_hy, eave_z), (wall_hx, -wall_hy, eave_z), (0.0, -wall_hy, ridge_z),
         (-wall_hx, wall_hy, eave_z), (wall_hx, wall_hy, eave_z), (0.0, wall_hy, ridge_z)],
        [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (0, 2, 5, 3), (1, 4, 5, 2)],
        mats["plaster"],
    )

    # Alternating corner stone quoins up all 4 corners
    quoin_rows = 12
    quoin_h = (eave_z - 0.72) / quoin_rows
    for sx in (-1, 1):
        for sy in (-1, 1):
            for r in range(quoin_rows):
                qz = 0.72 + (r + 0.5) * quoin_h
                qx_w = 0.36 if (r % 2 == 0) else 0.22
                qy_d = 0.22 if (r % 2 == 0) else 0.36
                qmat = mats["trim"] if r % 3 == 0 else mats["stone"]
                cube(
                    "Corner quoin",
                    (sx * (wall_hx - qx_w * 0.5 + 0.065), sy * (wall_hy - qy_d * 0.5 + 0.065), qz),
                    (qx_w, qy_d, quoin_h - 0.018),
                    qmat,
                    bevel=0.014,
                )

    # Small exposed stone masonry patches on plaster faces (matches concept board)
    # (yaw, local_x, z_base, seed)
    patch_specs = [
        (0.0, -1.98, 2.24, 17),
        (0.0, 1.88, 3.65, 29),
        (pi, -1.92, 3.72, 41),
        (pi * 0.5, -1.46, 1.92, 59),
        (-pi * 0.5, 1.44, 2.15, 71),
    ]
    for yaw, px, pz, seed in patch_specs:
        y_w = -wall_hy if yaw in (0.0, pi) else -wall_hx
        for idx in range(5):
            bx = px + ((idx % 2) - 0.5) * 0.24 * (1.0 if idx < 3 else 0.6)
            bz = pz + (idx // 2) * 0.16
            bw = 0.20 + 0.14 * _hash01(seed + idx * 7)
            _box_local((0.0, 0.0, 0.0), yaw, "Exposed brick", (bx, y_w - 0.015, bz), (bw, 0.05, 0.135), mats["stone"], bevel=0.0)

    # Dark timber horizontal beams, corner posts, side posts, mid-storey corbels & gable truss
    for z_beam in (mid_z, eave_z):
        b_h = 0.19 if z_beam == mid_z else 0.18
        b_w = 5.18 if z_beam == mid_z else 5.14
        b_d = 4.22 if z_beam == mid_z else 4.18
        for sy in (-1, 1):
            cube("Timber beam", (0.0, sy * (wall_hy + 0.06), z_beam), (b_w, 0.15, b_h), mats["timber"], bevel=0.012)
        for sx in (-1, 1):
            cube("Timber beam side", (sx * (wall_hx + 0.06), 0.0, z_beam), (0.15, b_d, b_h), mats["timber"], bevel=0.012)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cube("Corner post", (sx * (wall_hx + 0.03), sy * (wall_hy + 0.03), (mid_z + eave_z) * 0.5), (0.16, 0.16, eave_z - mid_z), mats["timber"], bevel=0.01)
    # Front/back vertical framing posts clear of windows & doors
    for yaw, y_f in ((0.0, -wall_hy - 0.04), (pi, -wall_hy - 0.04)):
        _box_local((0.0, 0.0, 0.0), yaw, "Mid upright", (-0.04, y_f, (plinth_h + mid_z) * 0.5), (0.13, 0.12, mid_z - plinth_h), mats["timber"], bevel=0.01)
        _box_local((0.0, 0.0, 0.0), yaw, "Upper upright", (-0.08, y_f, (mid_z + eave_z) * 0.5), (0.13, 0.12, eave_z - mid_z), mats["timber"], bevel=0.01)
        for cx in (-1.92, -1.04, -0.08, 0.96, 1.92):
            _box_local((0.0, 0.0, 0.0), yaw, "Mid corbel", (cx, y_f - 0.06, mid_z - 0.14), (0.11, 0.16, 0.14), mats["timber"], bevel=0.01)
        # Gable king post, tie beam, diagonal braces & projecting purlin ends
        tie_z = eave_z + gable_h * 0.44
        _box_local((0.0, 0.0, 0.0), yaw, "Gable tie", (0.0, y_f, tie_z), (2.78, 0.14, 0.13), mats["timber"], bevel=0.01)
        _box_local((0.0, 0.0, 0.0), yaw, "Gable king post", (0.0, y_f, eave_z + gable_h * 0.72), (0.13, 0.14, gable_h * 0.52), mats["timber"], bevel=0.01)
        _box_local((0.0, 0.0, 0.0), yaw, "Gable lower post", (-0.72, y_f, eave_z + gable_h * 0.22), (0.11, 0.13, gable_h * 0.44), mats["timber"], bevel=0.01)
        _box_local((0.0, 0.0, 0.0), yaw, "Gable lower post", (0.72, y_f, eave_z + gable_h * 0.22), (0.11, 0.13, gable_h * 0.44), mats["timber"], bevel=0.01)
        for sx in (-1, 1):
            p0, _ = _local_xf((0.0, 0.0, 0.0), yaw, (sx * 1.48, y_f, eave_z + 0.08))
            p1, _ = _local_xf((0.0, 0.0, 0.0), yaw, (sx * 0.58, y_f, tie_z + 0.52))
            _bar_between("Gable strut", p0, p1, 0.11, 0.10, mats["timber"], bevel=0.008)
            _box_local((0.0, 0.0, 0.0), yaw, "Purlin end", (sx * 1.42, y_f - 0.14, eave_z + gable_h * 0.46), (0.14, 0.34, 0.14), mats["timber"], bevel=0.01)
        _box_local((0.0, 0.0, 0.0), yaw, "Ridge purlin", (0.0, y_f - 0.18, ridge_z - 0.14), (0.15, 0.38, 0.15), mats["timber"], bevel=0.01)
    # Side wall center uprights and braces
    for yaw, x_f in ((pi * 0.5, -wall_hx - 0.04), (-pi * 0.5, -wall_hx - 0.04)):
        _box_local((0.0, 0.0, 0.0), yaw, "Side upright", (0.0, x_f, (plinth_h + eave_z) * 0.5), (0.14, 0.12, eave_z - plinth_h), mats["timber"], bevel=0.01)
        for sx in (-1, 1):
            p0, _ = _local_xf((0.0, 0.0, 0.0), yaw, (sx * 1.72, x_f, mid_z + 0.08))
            p1, _ = _local_xf((0.0, 0.0, 0.0), yaw, (sx * 1.42, x_f, eave_z - 0.08))
            _bar_between("Side upper brace", p0, p1, 0.09, 0.09, mats["timber"], bevel=0.008)

    # Front (-Y) hero doorway (height 2.42m), sunburst plaque, wall lantern & ground window
    _arched_door_local((0.0, -wall_hy, 0.0), 0.0, "Front door", 0.96, 0.0, 1.12, 1.86, mats, plaque=True, wall_lantern=True)
    _arched_window_local((0.0, -wall_hy, 0.0), 0.0, "Front win G", -1.10, 1.18, 0.84, 0.84, mats, shutters=True, flowerbox=True, seed=10)
    _arched_window_local((0.0, -wall_hy, 0.0), 0.0, "Front win U", 0.96, 3.60, 0.90, 0.86, mats, shutters=True, flowerbox=True, seed=20)
    _arched_window_local((0.0, -wall_hy, 0.0), 0.0, "Front attic", 0.0, 5.66, 0.62, 0.48, mats, shutters=False, flowerbox=False, seed=30)

    # Cantilevered front upper-floor balcony (left bay X=-1.10) with stone corbels & balusters
    bal_x, bal_w, bal_d = -1.10, 1.78, 0.68
    bal_y0 = -wall_hy
    bal_y1 = -wall_hy - bal_d
    bal_yc = 0.5 * (bal_y0 + bal_y1)
    cube("Balcony slab", (bal_x, bal_yc, mid_z + 0.06), (bal_w, bal_d + 0.08, 0.14), mats["trim"], bevel=0.016)
    for cx_off in (-0.68, 0.0, 0.68):
        cube("Balcony corbel top", (bal_x + cx_off, bal_y0 - 0.28, mid_z - 0.12), (0.20, 0.52, 0.22), mats["trim"], bevel=0.015)
        cube("Balcony corbel bot", (bal_x + cx_off, bal_y0 - 0.15, mid_z - 0.30), (0.16, 0.28, 0.18), mats["stone"], bevel=0.012)
    cube("Balcony curb", (bal_x, bal_y1 + 0.10, mid_z + 0.18), (bal_w, 0.18, 0.12), mats["stone"], bevel=0.012)
    for sx in (-1, 1):
        px = bal_x + sx * (bal_w * 0.5 - 0.11)
        _terrace_pier(f"Balcony pier {sx}", px, bal_y1 + 0.10, mid_z + 0.13, mid_z + 1.06, 0.20, 0.20, mats, emblem_faces=("-Y",), cap_overhang=0.03)
        cube("Balcony side rail", (px, bal_yc, mid_z + 0.88), (0.16, bal_d - 0.12, 0.08), mats["trim"], bevel=0.01)
    cube("Balcony front rail", (bal_x, bal_y1 + 0.10, mid_z + 0.88), (bal_w - 0.26, 0.18, 0.09), mats["trim"], bevel=0.014)
    for bi in range(6):
        bx = bal_x - 0.60 + bi * 0.24
        bal = lathe(
            f"Baluster {bi}",
            [(0.0, 0.0), (0.055, 0.0), (0.042, 0.12), (0.068, 0.30), (0.038, 0.48), (0.058, 0.60), (0.0, 0.60)],
            mats["trim"], segments=8, smooth=True,
        )
        bal.location = (bx, bal_y1 + 0.10, mid_z + 0.24)
    _arched_window_local((0.0, -wall_hy, 0.0), 0.0, "Balcony french", bal_x, mid_z + 0.18, 0.92, 1.24, mats, shutters=False, flowerbox=False, seed=35)
    # Cascading foliage & violet blossoms draping off balcony corners (matches concept board)
    _cascading_vine("Balcony vine L", (bal_x - 0.68, bal_y1 + 0.02, mid_z + 0.86), (0.0, -1.0), (1.0, 0.0), 1.05, 0.34, mats, flower_count=4, seed=201)
    _cascading_vine("Balcony vine R", (bal_x + 0.68, bal_y1 + 0.02, mid_z + 0.86), (0.0, -1.0), (1.0, 0.0), 0.92, 0.30, mats, flower_count=3, seed=217)

    # Back (+Y) facade: secondary arched door (height 2.30m) + 3 arched windows + attic window
    _arched_door_local((0.0, wall_hy, 0.0), pi, "Back door", -0.96, 0.0, 1.04, 1.78, mats, plaque=False, wall_lantern=False)
    _arched_window_local((0.0, wall_hy, 0.0), pi, "Back win G", 1.04, 1.18, 0.84, 0.84, mats, shutters=True, flowerbox=True, seed=40)
    _arched_window_local((0.0, wall_hy, 0.0), pi, "Back win UL", -1.02, 3.60, 0.84, 0.86, mats, shutters=True, flowerbox=True, seed=50)
    _arched_window_local((0.0, wall_hy, 0.0), pi, "Back win UR", 1.02, 3.60, 0.84, 0.86, mats, shutters=True, flowerbox=False, seed=60)
    _arched_window_local((0.0, wall_hy, 0.0), pi, "Back attic", 0.0, 5.66, 0.62, 0.48, mats, shutters=False, flowerbox=False, seed=70)
    _cascading_vine("Back vine", (2.06, wall_hy + 0.04, 2.75), (0.0, 1.0), (1.0, 0.0), 1.45, 0.42, mats, flower_count=6, seed=233)

    # Right (+X) and Left (-X) facades fully detailed for 90-degree rotations
    for yaw, tag, base_seed in ((pi * 0.5, "Right", 80), (-pi * 0.5, "Left", 120)):
        origin = (wall_hx if yaw > 0 else -wall_hx, 0.0, 0.0)
        for yi, wy in enumerate((-0.88, 0.88)):
            _arched_window_local(origin, yaw, f"{tag} win G{yi}", wy, 1.18, 0.72, 0.80, mats, shutters=True, flowerbox=(yi == 0), seed=base_seed + yi * 10)
            _arched_window_local(origin, yaw, f"{tag} win U{yi}", wy, 3.62, 0.72, 0.82, mats, shutters=True, flowerbox=(yi == 1), seed=base_seed + 20 + yi * 10)
    _cascading_vine("Left wall vine", (-wall_hx - 0.04, 0.0, 2.95), (-1.0, 0.0), (0.0, 1.0), 1.65, 0.50, mats, flower_count=7, seed=251)

    # Gable sloped roof with thick green slate shingles & varied shades via vertex color "Col"
    over_x = 2.86
    over_y = 2.42
    slope_angle = atan2(gable_h, over_x)
    slope_len = hypot(over_x, gable_h)
    shingle_rows = 9
    shingle_cols = 9
    row_step = slope_len / shingle_rows
    col_step = (over_y * 2.0) / shingle_cols
    for side in (-1, 1):
        sub = cube(
            "Roof substrate",
            (side * over_x * 0.5, 0.0, ridge_z - gable_h * 0.5 - 0.03),
            (slope_len + 0.08, over_y * 2.0, 0.16),
            mats["roof"],
            bevel=0.012,
            rotation=(0.0, side * slope_angle, 0.0),
        )
        _set_mesh_color(sub, (0.76, 0.82, 0.79, 1.0))
        for r in range(shingle_rows):
            dist = (r + 0.5) * row_step
            sx = side * (dist * cos(slope_angle))
            sz = ridge_z - dist * sin(slope_angle) + 0.075
            shift = col_step * 0.5 if (r % 2 == 1) else 0.0
            for c in range(shingle_cols + (1 if r % 2 == 1 else 0)):
                y0 = -over_y + c * col_step - shift
                y1 = y0 + col_step
                cy0 = max(-over_y + 0.02, y0)
                cy1 = min(over_y - 0.02, y1)
                sw = cy1 - cy0 - 0.018
                if sw < 0.14:
                    continue
                cy = 0.5 * (cy0 + cy1)
                # Leave room for chimney on -X slope and dormer on +X slope
                if side == -1 and 1.18 < abs(sx) < 1.98 and 0.52 < cy < 1.38:
                    continue
                if side == 1 and 0.90 < sx < 2.38 and -1.18 < cy < -0.10:
                    continue
                h = _hash01(side * 313 + r * 43 + c * 17)
                thick = 0.055 + 0.022 * h
                wobble_x = (h - 0.5) * 0.028
                tile = cube(
                    "Slate shingle",
                    (sx, cy, sz + 0.014 * _hash01(r * 19 + c * 29 + side)),
                    (row_step + 0.045, sw, thick),
                    mats["roof"],
                    bevel=0.014,
                    rotation=(wobble_x, side * (slope_angle - 0.03), 0.0),
                )
                shade = 0.62 + 0.42 * h
                g_shift = 0.94 + 0.12 * _hash01(r * 59 + c * 11)
                b_shift = 0.88 + 0.18 * _hash01(r * 7 + c * 61)
                _set_mesh_color(tile, (min(1.0, shade * 0.90), min(1.0, shade * g_shift), min(1.0, shade * b_shift), 1.0))
        # Bargeboards framing front and back gables
        for by in (-over_y + 0.04, over_y - 0.04):
            cube(
                "Bargeboard",
                (side * over_x * 0.5, by, ridge_z - gable_h * 0.5 - 0.05),
                (slope_len + 0.16, 0.11, 0.24),
                mats["timber"],
                bevel=0.012,
                rotation=(0.0, side * slope_angle, 0.0),
            )
        # Exposed timber rafter tails along eaves
        for ry in (-2.08, -1.38, -0.68, 0.0, 0.68, 1.38, 2.08):
            cube(
                "Rafter tail",
                (side * (wall_hx + 0.28), ry, eave_z + 0.02),
                (0.42, 0.095, 0.10),
                mats["timber"],
                bevel=0.0,
                rotation=(0.0, side * slope_angle, 0.0),
            )

    # Ridge cap with brass finials at both gable peaks
    rc = cube("Ridge cap", (0.0, 0.0, ridge_z + 0.09), (0.26, over_y * 2.0 + 0.12, 0.16), mats["roof"], bevel=0.022)
    _set_mesh_color(rc, (0.72, 0.80, 0.78, 1.0))
    for fy in (-over_y + 0.08, over_y - 0.08):
        cylinder("Ridge finial base", (0.0, fy, ridge_z + 0.22), 0.075, 0.14, mats["timber"], vertices=8)
        fin = lathe(
            "Ridge finial brass",
            [(0.0, 0.0), (0.065, 0.0), (0.045, 0.09), (0.082, 0.16), (0.032, 0.25), (0.0, 0.34)],
            mats["brass"], segments=8, smooth=True,
        )
        fin.location = (0.0, fy, ridge_z + 0.28)

    # Gabled dormer on +X roof slope (matches concept board)
    dy = -0.64
    cube("Dormer body", (1.62, dy, 6.18), (1.36, 0.96, 0.98), mats["plaster"], bevel=0.0)
    for dsy in (-0.48, 0.48):
        cube("Dormer corner", (2.30, dy + dsy, 6.18), (0.10, 0.10, 1.00), mats["timber"], bevel=0.008)
    _box_local((2.32, dy, 0.0), pi * 0.5, "Dormer window", (0.0, 0.0, 6.24), (0.50, 0.08, 0.52), mats["glow"], bevel=0.0)
    _box_local((2.32, dy, 0.0), pi * 0.5, "Dormer mullion", (0.0, -0.04, 6.24), (0.045, 0.05, 0.54), mats["timber"], bevel=0.0)
    _box_local((2.32, dy, 0.0), pi * 0.5, "Dormer sill", (0.0, -0.06, 5.95), (0.70, 0.16, 0.08), mats["trim"], bevel=0.01)
    for dside in (-1, 1):
        dslope = cube(
            "Dormer roof",
            (1.62, dy + dside * 0.34, 6.84),
            (1.74, 0.72, 0.10),
            mats["roof"],
            bevel=0.012,
            rotation=(-dside * 0.62, 0.0, 0.0),
        )
        _set_mesh_color(dslope, (0.78, 0.88, 0.82, 1.0))
        cube(
            "Dormer barge",
            (2.44, dy + dside * 0.34, 6.82),
            (0.08, 0.74, 0.14),
            mats["timber"],
            bevel=0.008,
            rotation=(-dside * 0.62, 0.0, 0.0),
        )
    drc = cube("Dormer ridge", (1.62, dy, 7.06), (1.76, 0.14, 0.10), mats["roof"], bevel=0.014)
    _set_mesh_color(drc, (0.74, 0.84, 0.80, 1.0))
    _cone_local((2.44, dy, 7.16), 0.0, "Dormer finial", (0.0, 0.0, 0.0), 0.045, 0.01, 0.16, mats["brass"], vertices=6)

    # Coursed stone chimney on -X roof slope with stepped limestone cap & iron pots
    chx, chy = -1.56, 0.96
    cube("Chimney core", (chx, chy, 6.72), (0.68, 0.72, 2.02), mats["stone"], bevel=0.018)
    for r in range(6):
        cz = 6.26 + r * 0.24
        for face_y in (-1, 1):
            cube("Chimney course", (chx, chy + face_y * 0.37, cz), (0.70, 0.04, 0.19), mats["stone"], bevel=0.0)
        for face_x in (-1, 1):
            cube("Chimney course", (chx + face_x * 0.35, chy, cz), (0.04, 0.74, 0.19), mats["stone"], bevel=0.0)
    cube("Chimney cap lower", (chx, chy, 7.72), (0.82, 0.86, 0.11), mats["trim"], bevel=0.015)
    cube("Chimney cap top", (chx, chy, 7.86), (0.94, 0.98, 0.12), mats["trim"], bevel=0.018)
    for py_off in (-0.17, 0.17):
        cylinder("Chimney pot", (chx, chy + py_off, 8.08), 0.11, 0.32, mats["iron"], vertices=10)
        cylinder("Chimney pot rim", (chx, chy + py_off, 8.24), 0.135, 0.045, mats["iron"], vertices=10)

    _save_terraced_asset("canal_townhouse", ROOT / "assets" / "models" / "city" / "terraced")


def _build_canal_bridge(mats):
    new_scene("canal_bridge")
    half_len = 3.50
    deck_thick = 0.22
    arch_half_span = 2.65
    arch_spring_z = -1.60
    arch_crown_z = 0.60
    # Exact circular arc through (+/-2.65, -1.60) and (0.0, 0.60)
    arch_zc = (arch_crown_z ** 2 - arch_spring_z ** 2 - arch_half_span ** 2) / (2.0 * (arch_crown_z - arch_spring_z))
    arch_r = arch_crown_z - arch_zc
    arch_ang_max = acos(max(-1.0, min(1.0, arch_half_span / arch_r)))
    # Note: sin(theta) gives z; arc spans from pi/2 - dtheta to pi/2 + dtheta
    dtheta = atan2(arch_half_span, arch_spring_z - arch_zc)

    def deck_z(y):
        return 0.04 + 1.05 * (1.0 - (y / half_len) ** 2)

    def arch_z(y):
        return arch_zc + max(0.0, arch_r ** 2 - y ** 2) ** 0.5

    # Paved curved stone deck (14 segments matching runtime collider, X full width 7.0 via cornice)
    n_deck = 14
    walk_hx = 3.40
    for i in range(n_deck):
        y0 = -half_len + (2.0 * half_len) * i / n_deck
        y1 = -half_len + (2.0 * half_len) * (i + 1) / n_deck
        ym = 0.5 * (y0 + y1)
        z0, z1 = deck_z(y0), deck_z(y1)
        zm = deck_z(ym)
        dy = y1 - y0
        dz = z1 - z0
        pitch = atan2(dz, dy)
        seg_len = hypot(dy, dz)
        # Main solid deck slab of thickness ~0.22 following curve
        verts = [
            (-walk_hx, y0, z0 - deck_thick), (walk_hx, y0, z0 - deck_thick),
            (walk_hx, y1, z1 - deck_thick), (-walk_hx, y1, z1 - deck_thick),
            (-walk_hx, y0, z0), (walk_hx, y0, z0),
            (walk_hx, y1, z1), (-walk_hx, y1, z1),
        ]
        faces = [
            (4, 5, 6, 7), (0, 3, 2, 1), (0, 1, 5, 4),
            (2, 3, 7, 6), (1, 2, 6, 5), (3, 0, 4, 7),
        ]
        geometry(f"Bridge deck {i}", verts, faces, mats["stone"])
        # Subtle beveled stone curb + layered side cornice caps (total X width = 7.00)
        for sx in (-1, 1):
            cube(
                f"Bridge curb {i}",
                (sx * 3.18, ym, zm + 0.08),
                (0.34, seg_len + 0.02, 0.16),
                mats["stone"],
                bevel=0.014,
                rotation=(pitch, 0.0, 0.0),
            )
            cube(
                f"Bridge cornice lower {i}",
                (sx * 3.41, ym, zm - 0.16),
                (0.12, seg_len + 0.02, 0.11),
                mats["trim"],
                bevel=0.0,
                rotation=(pitch, 0.0, 0.0),
            )
            cube(
                f"Bridge cornice cap {i}",
                (sx * 3.44, ym, zm - 0.06),
                (0.12, seg_len + 0.02, 0.09),
                mats["trim"],
                bevel=0.012,
                rotation=(pitch, 0.0, 0.0),
            )
        # Paving joints across clear walkway (5 flat slabs)
        pave_w = (2.98 * 2.0) / 5.0
        for p in range(5):
            px = -2.98 + (p + 0.5) * pave_w
            cube(
                "Deck paver",
                (px, ym, zm - 0.018),
                (pave_w - 0.025, seg_len - 0.022, 0.04),
                mats["trim"] if (i + p) % 3 == 0 else mats["stone"],
                bevel=0.0,
                rotation=(pitch, 0.0, 0.0),
            )

    # Open barrel vault intrados (no solid fill under arch!) + spandrel walls above arch curve
    n_arch = 22
    vault_hx = 3.34
    for i in range(n_arch):
        t0 = i / n_arch
        t1 = (i + 1) / n_arch
        ang0 = (pi * 0.5 - dtheta) + 2.0 * dtheta * t0
        ang1 = (pi * 0.5 - dtheta) + 2.0 * dtheta * t1
        y0 = arch_r * cos(ang0)
        z0 = arch_zc + arch_r * sin(ang0)
        y1 = arch_r * cos(ang1)
        z1 = arch_zc + arch_r * sin(ang1)
        # Keep top of spandrel slightly below curved deck underside
        top0 = max(z0 + 0.05, deck_z(y0) - 0.14)
        top1 = max(z1 + 0.05, deck_z(y1) - 0.14)
        # Ensure vault shell stays strictly open below arch curve (z0/z1 -> top)
        verts = [
            (-vault_hx, y0, z0), (vault_hx, y0, z0),
            (vault_hx, y1, z1), (-vault_hx, y1, z1),
            (-vault_hx, y0, top0), (vault_hx, y0, top0),
            (vault_hx, y1, top1), (-vault_hx, y1, top1),
        ]
        # y0 > y1 since ang increases from right (+y) to left (-y)
        faces = [
            (0, 1, 2, 3),  # intrados facing downward into open arch
            (4, 7, 6, 5),  # top face under deck
            (0, 4, 5, 1),  # radial end
            (2, 6, 7, 3),  # radial end
            (1, 5, 6, 2),  # +X spandrel side
            (3, 7, 4, 0),  # -X spandrel side
        ]
        geometry(f"Bridge vault {i}", verts, faces, mats["stone"])

    # Individual proud radial voussoirs on BOTH -X and +X faces
    n_vous = 19
    for sx in (-1, 1):
        x_in = sx * 3.30
        for i in range(n_vous):
            a0 = (pi * 0.5 - dtheta) + 2.0 * dtheta * (i / n_vous) + 0.008
            a1 = (pi * 0.5 - dtheta) + 2.0 * dtheta * ((i + 1) / n_vous) - 0.008
            is_key = (i == n_vous // 2)
            r_out = arch_r + (0.31 if is_key else 0.25)
            x_out = sx * (3.47 if is_key else 3.43)
            _wedge_voussoir_x(f"Bridge voussoir {sx}-{i}", x_in, x_out, arch_zc, arch_r - 0.01, r_out, a0, a1, mats["trim"])
        # Central sculpted sunburst keystone crest between arch crown and deck curb
        _sunburst_medallion((sx * 3.42, 0.0, 0.0), pi * 0.5 * sx, f"Bridge crest {sx}", (0.0, 0.0, 0.96), 0.44, mats["trim"], mats["brass"], depth=0.070)

    # Side abutments (|Y| in [2.65, 3.50], dropping down to Z = -1.60 with flared footing)
    for sy in (-1, 1):
        y_in = sy * arch_half_span
        y_out = sy * half_len
        y0, y1 = (min(y_in, y_out), max(y_in, y_out))
        z_t0, z_t1 = deck_z(y0) - 0.14, deck_z(y1) - 0.14
        verts = [
            (-3.36, y0, arch_spring_z), (3.36, y0, arch_spring_z),
            (3.36, y1, arch_spring_z), (-3.36, y1, arch_spring_z),
            (-3.36, y0, z_t0), (3.36, y0, z_t0),
            (3.36, y1, z_t1), (-3.36, y1, z_t1),
        ]
        faces = [
            (0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4),
            (2, 3, 7, 6), (1, 2, 6, 5), (3, 0, 4, 7),
        ]
        geometry(f"Bridge abutment {sy}", verts, faces, mats["stone"])
        # Flared stone waterline footing
        cube("Abutment footing", (0.0, 0.5 * (y0 + y1), arch_spring_z + 0.16), (6.92, (y1 - y0) + 0.06, 0.32), mats["stone"], bevel=0.018)
        # Coursed ashlar facing blocks on both sides of abutments
        for sx in (-1, 1):
            yaw = pi * 0.5 if sx > 0 else -pi * 0.5
            x_a = y0 if sx > 0 else -y1
            x_b = y1 if sx > 0 else -y0
            _coursed_strip_local(
                (sx * 3.36, 0.0, 0.0), yaw, f"Abutment stone {sx}-{sy}",
                x_a, x_b,
                arch_spring_z + 0.32, min(z_t0, z_t1) - 0.04, 0.0,
                5, 0.44, 0.06, mats["stone"], seed_base=400 + sx * 17 + sy * 31, bevel=0.012,
            )

    # 8 decorated piers (clear walk width even at pier caps = 2*(3.20 - 0.255) = 5.89m >= 5.8m)
    # Zero rails across bridge ends (Y = +/-3.5 stay completely open)
    pier_ys = (-3.22, -1.16, 1.16, 3.22)
    rail_x = 3.20
    for sx in (-1, 1):
        out_face = "+X" if sx > 0 else "-X"
        for idx, py in enumerate(pier_ys):
            zb = deck_z(py) - 0.18
            is_end = idx in (0, 3)
            pw = 0.44 if is_end else 0.40
            p_top = deck_z(py) + (1.28 if is_end else 1.18)
            faces_emb = ("-Y", "+Y", out_face) if is_end else (out_face,)
            _terrace_pier(f"Bridge pier {sx}-{idx}", sx * rail_x, py, zb, p_top, pw, pw, mats, emblem_faces=faces_emb, cap_overhang=0.035)
        # 3 curved wrought-iron diamond/scroll rail spans following deck height
        spans = ((-2.98, -1.37, 3), (-0.95, 0.95, 4), (1.37, 2.98, 3))
        for si, (sy0, sy1, bays) in enumerate(spans):
            def z_bot_f(t, y0=sy0, y1=sy1):
                return deck_z(y0 + (y1 - y0) * t) + 0.20

            def z_top_f(t, y0=sy0, y1=sy1):
                return deck_z(y0 + (y1 - y0) * t) + 0.90

            _diamond_iron_panel(
                f"Bridge rail {sx}-{si}",
                sx * rail_x, sy0, sx * rail_x, sy1,
                z_bot_f, z_top_f, bays, mats, frieze=True, brass_boss=True,
            )
        # Trailing violet flowers & ivy cascading over bridge arch flanks
        for sy in (-1, 1):
            _cascading_vine(
                f"Bridge vine {sx}-{sy}",
                (sx * 3.40, sy * 1.92, deck_z(1.92) + 0.08),
                (sx, 0.0), (0.0, 1.0), 1.05, 0.88, mats, flower_count=8, seed=500 + sx * 37 + sy * 19,
            )
            foliage_puff(
                f"Bridge moss {sx}-{sy}",
                (sx * 3.44, sy * 2.92, arch_spring_z + 0.26),
                (0.18, 0.34, 0.18), mats["leaves_dark"], phase=sx + sy * 2.1, subdivisions=1, jitter=0.18,
            )

    _save_terraced_asset("canal_bridge", ROOT / "assets" / "models" / "city" / "terraced")


def _build_terrace_stairs(mats):
    new_scene("terrace_stairs")
    run = 3.60
    rise = 1.08
    steps = 8
    tread = run / steps
    riser = rise / steps
    walk_hx = 3.20  # clear walk width 6.40m
    cheek_in = 3.20
    cheek_out = 3.82
    cheek_w = cheek_out - cheek_in
    cheek_cx = 0.5 * (cheek_in + cheek_out)
    rail_x = 3.61  # outside X = +/-3.35 (pier inner face +/-3.39, cap inner +/-3.355)

    # Solid inner step core so stairs are watertight from every angle including back (+Y)
    for i in range(steps):
        y0 = -run * 0.5 + i * tread
        y1 = y0 + tread
        z_top = (i + 1) * riser
        cube(f"Step core {i}", (0.0, 0.5 * (y0 + y1), z_top * 0.5), (walk_hx * 2.0, tread, z_top), mats["stone"], bevel=0.0)
        # Individually laid beveled tread slabs with subtle bullnose nosing
        slabs = 4
        sw = (walk_hx * 2.0) / slabs
        for s in range(slabs):
            sx = -walk_hx + (s + 0.5) * sw
            tmat = mats["trim"] if (i + s) % 3 == 0 else mats["stone"]
            cube(
                f"Step tread {i}-{s}",
                (sx, 0.5 * (y0 + y1) - 0.015, z_top - 0.025),
                (sw - 0.018, tread + 0.032, 0.052),
                tmat,
                bevel=0.010,
            )
        # Coursed riser facing blocks
        if riser > 0.08:
            for s in range(3):
                rx = -walk_hx + (s + 0.5) * (walk_hx * 2.0 / 3.0)
                cube(
                    f"Step riser {i}-{s}",
                    (rx, y0 - 0.008, z_top - riser * 0.55),
                    ((walk_hx * 2.0 / 3.0) - 0.018, 0.035, riser - 0.016),
                    mats["stone"],
                    bevel=0.008,
                )

    # Cheek walls flanking stairs (open at both ends Y = +/-1.8) + sloped stone cap + outer ashlar
    slope_ang = atan2(rise, run)
    slope_len = hypot(run, rise)
    for sx in (-1, 1):
        # Solid stepped cheek wedge descending to Z = 0.0
        for i in range(steps):
            y0 = -run * 0.5 + i * tread
            z_top = (i + 1) * riser + 0.14
            cube(
                f"Cheek body {sx}-{i}",
                (sx * cheek_cx, y0 + tread * 0.5, z_top * 0.5),
                (cheek_w, tread + 0.01, z_top),
                mats["stone"],
                bevel=0.0,
            )
        # Sloped limestone coping cap running along the cheek
        cube(
            f"Cheek cap {sx}",
            (sx * cheek_cx, 0.0, rise * 0.5 + 0.14),
            (cheek_w + 0.08, slope_len + 0.06, 0.12),
            mats["trim"],
            bevel=0.016,
            rotation=(slope_ang, 0.0, 0.0),
        )
        # Outer coursed ashlar stone blocks on stair cheek walls
        yaw = pi * 0.5 if sx > 0 else -pi * 0.5
        for row in range(4):
            zb = 0.0 + row * 0.27
            zt = zb + 0.27
            y_min = -run * 0.5 + max(0.0, (zb - 0.14) / (rise / run))
            if y_min < run * 0.5 - 0.20:
                x_a = y_min if sx > 0 else -run * 0.5
                x_b = run * 0.5 if sx > 0 else -y_min
                _coursed_strip_local(
                    (sx * cheek_out, 0.0, 0.0), yaw, f"Cheek stone {sx}-{row}",
                    x_a, x_b,
                    zb, min(zt, 1.18), 0.0, 1, 0.48, 0.055, mats["stone"],
                    seed_base=700 + sx * 19 + row * 41, bevel=0.012,
                )
        # Lower & upper ornate stone piers (inner face at |X| = 3.61 - 0.22 = 3.39; cap at 3.355 > 3.35)
        out_face = "+X" if sx > 0 else "-X"
        _terrace_pier(
            f"Stair pier low {sx}", sx * rail_x, -1.58, 0.0, 1.38,
            0.44, 0.44, mats, emblem_faces=("-Y", out_face), cap_overhang=0.035,
        )
        _terrace_pier(
            f"Stair pier high {sx}", sx * rail_x, 1.58, 0.0, rise + 1.24,
            0.44, 0.44, mats, emblem_faces=("+Y", out_face), cap_overhang=0.035,
        )
        # Sloped decorative wrought-iron balustrade rail following stair climb
        y_r0, y_r1 = -1.35, 1.35

        def z_bot_s(t):
            return 0.22 + rise * (t * (y_r1 - y_r0) + (y_r0 + run * 0.5)) / run + 0.08

        def z_top_s(t):
            return z_bot_s(t) + 0.72

        _diamond_iron_panel(
            f"Stair rail {sx}", sx * rail_x, y_r0, sx * rail_x, y_r1,
            z_bot_s, z_top_s, 4, mats, frieze=True, brass_boss=True,
        )
        # Restrained moss & violet accent near lower outer cheek corner
        foliage_puff(f"Stair moss {sx}", (sx * 3.88, -1.42, 0.14), (0.16, 0.28, 0.14), mats["leaves_dark"], phase=sx * 1.9, subdivisions=1, jitter=0.18)
        foliage_puff(f"Stair flower {sx}", (sx * 3.92, -1.32, 0.26), (0.075, 0.075, 0.068), mats["flower"], phase=sx, subdivisions=1, jitter=0.12)

    _save_terraced_asset("terrace_stairs", ROOT / "assets" / "models" / "city" / "terraced")


def _build_ornate_lamp(mats):
    new_scene("ornate_lamp")
    # Stepped carved stone pedestal with relief panels & brass sunburst medallions
    cube("Pedestal plinth", (0.0, 0.0, 0.07), (0.50, 0.50, 0.14), mats["stone"], bevel=0.018)
    cube("Pedestal base trim", (0.0, 0.0, 0.165), (0.44, 0.44, 0.05), mats["trim"], bevel=0.010)
    cube("Pedestal shaft", (0.0, 0.0, 0.41), (0.36, 0.36, 0.44), mats["stone"], bevel=0.015)
    for yaw in (0.0, pi * 0.5, pi, -pi * 0.5):
        _sunburst_medallion((0.0, 0.0, 0.0), yaw, "Pedestal sun", (0.0, -0.18, 0.41), 0.24, mats["trim"], mats["brass"], depth=0.024)
    cube("Pedestal cap lower", (0.0, 0.0, 0.65), (0.42, 0.42, 0.05), mats["trim"], bevel=0.010)
    cube("Pedestal cap", (0.0, 0.0, 0.72), (0.48, 0.48, 0.09), mats["trim"], bevel=0.016)

    # Turned iron base, shaft & brass collars
    lamp_base = lathe(
        "Lamp shaft",
        [
            (0.0, 0.76), (0.16, 0.76), (0.15, 0.84), (0.11, 0.90),
            (0.125, 0.98), (0.088, 1.06), (0.072, 1.24), (0.084, 1.48),
            (0.062, 1.62), (0.056, 2.15), (0.064, 2.26), (0.050, 2.78), (0.0, 2.78),
        ],
        mats["iron"], segments=12, smooth=True,
    )
    lamp_base.location = (0.0, 0.0, 0.0)
    for cz, cr, ch in ((0.96, 0.132, 0.045), (1.50, 0.092, 0.045), (2.24, 0.078, 0.040), (2.74, 0.070, 0.045)):
        cylinder("Brass collar", (0.0, 0.0, cz), cr, ch, mats["brass"], vertices=12)

    # Smooth curved shepherd crook in XZ plane peaking above lamp and ending at (0.48, 0, 3.42)
    crook_pts = []
    crook_r = []
    n_c = 20
    # Bezier curve P0=(0,2.76) P1=(0,3.88) P2=(0.56,3.84) P3=(0.48,3.42)
    p0, p1, p2, p3 = (0.0, 2.76), (0.0, 3.92), (0.58, 3.84), (0.48, 3.42)
    for i in range(n_c + 1):
        t = i / n_c
        mt = 1.0 - t
        cx = mt ** 3 * p0[0] + 3 * mt ** 2 * t * p1[0] + 3 * mt * t ** 2 * p2[0] + t ** 3 * p3[0]
        cz = mt ** 3 * p0[1] + 3 * mt ** 2 * t * p1[1] + 3 * mt * t ** 2 * p2[1] + t ** 3 * p3[1]
        crook_pts.append((cx, 0.0, cz))
        crook_r.append(0.048 - 0.018 * t)
    _tube_path("Shepherd crook", crook_pts, crook_r, mats["iron"], segments=10, smooth=True)
    # Decorative curled wrought-iron scroll brace under the crook
    scroll_pts = []
    for i in range(13):
        t = i / 12.0
        ang = -0.35 + t * 3.8
        sx = 0.21 + 0.14 * cos(ang) * (1.0 - 0.35 * t)
        sz = 3.12 + 0.20 * sin(ang) * (1.0 - 0.25 * t)
        scroll_pts.append((sx, 0.0, sz))
    _tube_path("Crook scroll", scroll_pts, 0.018, mats["iron"], segments=6, smooth=True)
    _bar_between("Crook strut", (0.04, 0.0, 2.74), (0.26, 0.0, 3.64), 0.028, 0.028, mats["iron"])
    cylinder("Scroll rosette", (0.22, 0.0, 3.14), 0.035, 0.055, mats["brass"], vertices=8, rotation=(pi * 0.5, 0.0, 0.0))
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.036, location=(0.48, 0.0, 3.42))
    bpy.context.object.name = "Crook tip brass"
    bpy.context.object.data.materials.append(mats["brass"])

    # Hanging framed lantern with WindowGlow glass center EXACTLY at Blender (0.48, 0.0, 2.94)
    lx, ly, lz = 0.48, 0.0, 2.94
    _strut_between("Lantern chain", (lx, ly, 3.42), (lx, ly, 3.29), 0.014, mats["iron"], segments=6)
    _ring_mesh("Lantern loop", (lx, ly, 3.30), 0.032, 0.010, mats["brass"], major_segs=10, minor_segs=4, rotation=(pi * 0.5, 0.0, 0.0))
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.105, radius2=0.145, depth=0.34, location=(lx, ly, lz))
    glass_obj = bpy.context.object
    glass_obj.name = "WindowGlow"
    glass_obj.data.materials.append(mats["glow"])
    # 6 tapered corner iron cage bars framing the hexagonal lantern glass
    for k in range(6):
        ang = k * (pi / 3.0)
        p_b = (lx + 0.114 * cos(ang), ly + 0.114 * sin(ang), lz - 0.175)
        p_t = (lx + 0.156 * cos(ang), ly + 0.156 * sin(ang), lz + 0.175)
        _strut_between(f"Lantern bar {k}", p_b, p_t, 0.014, mats["iron"], segments=5)
    cylinder("Lantern brass rim top", (lx, ly, lz + 0.18), 0.168, 0.032, mats["brass"], vertices=6)
    cylinder("Lantern brass rim bot", (lx, ly, lz - 0.18), 0.125, 0.030, mats["brass"], vertices=6)
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.225, radius2=0.055, depth=0.14, location=(lx, ly, lz + 0.26))
    bpy.context.object.name = "Lantern hood"
    bpy.context.object.data.materials.append(mats["iron"])
    cylinder("Lantern chimney", (lx, ly, lz + 0.34), 0.055, 0.04, mats["brass"], vertices=8)
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.118, radius2=0.016, depth=0.10, location=(lx, ly, lz - 0.24))
    bpy.context.object.name = "Lantern drop"
    bpy.context.object.data.materials.append(mats["iron"])
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.028, radius2=0.008, depth=0.05, location=(lx, ly, lz - 0.30))
    bpy.context.object.name = "Lantern tip"
    bpy.context.object.data.materials.append(mats["brass"])

    _save_terraced_asset("ornate_lamp", ROOT / "assets" / "models" / "city" / "terraced")


def _build_terrace_rail(mats):
    new_scene("terrace_rail")
    # Straight reusable railing along X from -1.0 to +1.0, centered Y=0 (depth <= 0.38 <= 0.40), Z=0..1.20
    cube("Rail curb", (0.0, 0.0, 0.07), (1.50, 0.20, 0.14), mats["stone"], bevel=0.012)
    cube("Rail curb cap", (0.0, 0.0, 0.16), (1.52, 0.24, 0.04), mats["trim"], bevel=0.008)
    for sx in (-1, 1):
        _terrace_pier(
            f"Rail post {sx}", sx * 0.84, 0.0, 0.0, 1.20,
            0.24, 0.26, mats, emblem_faces=("-Y", "+Y"), cap_overhang=0.04,
        )
    _diamond_iron_panel(
        "Rail center", -0.71, 0.0, 0.71, 0.0,
        lambda t: 0.24, lambda t: 0.90, 3, mats, frieze=True, brass_boss=True,
    )
    _save_terraced_asset("terrace_rail", ROOT / "assets" / "models" / "city" / "terraced")


def build_terraced_kit():
    mats = _build_terraced_materials()
    _build_canal_townhouse(mats)
    _build_canal_bridge(mats)
    _build_terrace_stairs(mats)
    _build_ornate_lamp(mats)
    _build_terrace_rail(mats)
    default_scene = bpy.data.scenes.get("Scene")
    if default_scene is not None:
        bpy.data.scenes.remove(default_scene)
    bpy.context.window.scene = bpy.data.scenes.get("canal_townhouse")
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "art_source" / "city_terraced.blend"))


def _make_broadleaf_textured_mat(name, image_path, tint=(1.0, 1.0, 1.0), alpha_clip=False, roughness=0.78):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.12

    img = bpy.data.images.load(str(image_path), check_existing=True)
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"

    if tint != (1.0, 1.0, 1.0):
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs[7].default_value = (*tint, 1.0)
        nt.links.new(tex.outputs["Color"], mix.inputs[6])
        nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    else:
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    if alpha_clip:
        if hasattr(mat, "blend_method"):
            mat.blend_method = "CLIP"
        if hasattr(mat, "alpha_threshold"):
            mat.alpha_threshold = 0.5
        gt = nt.nodes.new("ShaderNodeMath")
        gt.operation = "GREATER_THAN"
        gt.inputs[1].default_value = 0.5
        nt.links.new(tex.outputs["Alpha"], gt.inputs[0])
        nt.links.new(gt.outputs["Value"], bsdf.inputs["Alpha"])

    return mat


def _link_uv_mesh(name, verts, faces, mat, uvs=None, smooth=False, custom_normals=None):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    if uvs is not None:
        uv_layer = mesh.uv_layers.new(name="UVMap")
        for poly in mesh.polygons:
            for loop_idx in poly.loop_indices:
                v_idx = mesh.loops[loop_idx].vertex_index
                uv_layer.data[loop_idx].uv = uvs[v_idx]
    if smooth:
        for poly in mesh.polygons:
            poly.use_smooth = True
    mesh.update()
    if custom_normals is not None:
        mesh.normals_split_custom_set_from_vertices(custom_normals)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def _build_uv_tube(name, points, radii, mat, segments=10, v_start=0.0, v_end=1.0):
    verts, uvs, rings = [], [], []
    n_pts = len(points)
    for i, (pt, rad) in enumerate(zip(points, radii)):
        p = Vector(pt)
        if i == 0:
            tangent = (Vector(points[1]) - p).normalized()
        elif i == n_pts - 1:
            tangent = (p - Vector(points[-2])).normalized()
        else:
            tangent = (Vector(points[i + 1]) - Vector(points[i - 1])).normalized()

        ref = Vector((0, 0, 1)) if abs(tangent.z) < 0.9 else Vector((1, 0, 0))
        side = tangent.cross(ref).normalized()
        up = side.cross(tangent).normalized()
        v_coord = v_start + (v_end - v_start) * (i / max(1, n_pts - 1))
        ring = []
        for s in range(segments + 1):
            ang = 2.0 * pi * s / segments
            offset = (side * cos(ang) + up * sin(ang)) * rad
            ring.append(len(verts))
            verts.append(tuple(p + offset))
            uvs.append((s / segments * 1.5, v_coord))
        rings.append(ring)

    faces = []
    for k in range(len(rings) - 1):
        r0, r1 = rings[k], rings[k + 1]
        for s in range(segments):
            faces.append((r0[s], r0[s + 1], r1[s + 1], r1[s]))
    return _link_uv_mesh(name, verts, faces, mat, uvs=uvs, smooth=True)


def _add_arched_leaf_card(verts, faces, uvs, normals, center, rot_euler, width, height, uv_rect, canopy_center, arch=0.22):
    u0, v0, u1, v1 = uv_rect
    rot_m = Euler(rot_euler, "XYZ").to_matrix()
    c_vec = Vector(center)
    base_idx = len(verts)
    cols, rows = 3, 2
    for ry in range(rows + 1):
        ty = ry / rows
        for rx in range(cols + 1):
            tx = rx / cols
            lx = (tx - 0.5) * width
            lz = (ty - 0.5) * height
            dx = (tx - 0.5) * 2.0
            dy = (ty - 0.5) * 2.0
            ly = -arch * (dx * dx + dy * dy) * 0.5 * min(width, height)
            world_p = c_vec + rot_m @ Vector((lx, ly, lz))
            verts.append(tuple(world_p))
            uvs.append((u0 + tx * (u1 - u0), v0 + ty * (v1 - v0)))
            normals.append(tuple((world_p - canopy_center).normalized()))

    stride = cols + 1
    for ry in range(rows):
        for rx in range(cols):
            a = base_idx + ry * stride + rx
            b = a + 1
            c = a + stride
            d = c + 1
            faces.append((a, b, d, c))


def build_broadleaf_tree():
    """Build approved HD-2D broadleaf plaza tree with octagonal curb and alpha-cutout leaf cards."""
    new_scene("broadleaf_tree")
    mat_dir = ROOT / "assets" / "materials"
    curb_mat = surface("TerraceTrim", (0.74, 0.68, 0.57), roughness=0.68)
    moss_mat = surface("BroadleafMoss", (0.16, 0.27, 0.14), roughness=0.88)
    core_mat = surface("BroadleafCore", (0.065, 0.125, 0.095), roughness=0.88)
    bark_mat = _make_broadleaf_textured_mat("BroadleafBark", mat_dir / "broadleaf_bark.png", roughness=0.85)
    leaf_shadow_mat = _make_broadleaf_textured_mat(
        "BroadleafLeavesShadow", mat_dir / "broadleaf_atlas.png", tint=(0.56, 0.72, 0.62), alpha_clip=True, roughness=0.84
    )
    leaf_mid_mat = _make_broadleaf_textured_mat(
        "BroadleafLeavesMid", mat_dir / "broadleaf_atlas.png", tint=(0.82, 0.90, 0.64), alpha_clip=True, roughness=0.78
    )
    leaf_sun_mat = _make_broadleaf_textured_mat(
        "BroadleafLeavesSun", mat_dir / "broadleaf_atlas.png", tint=(0.96, 0.98, 0.72), alpha_clip=True, roughness=0.74
    )

    # Low octagonal cream-limestone curb
    segs, r_outer, r_inner, h_base, h_rim = 8, 0.86, 0.68, 0.16, 0.23
    verts, faces, rings = [], [], []
    for rad, z in [(r_outer, 0.0), (r_outer, h_base), (r_outer + 0.03, h_base), (r_outer + 0.03, h_rim), (r_inner, h_rim), (r_inner, 0.12)]:
        ring = []
        for s in range(segs):
            ang = (2.0 * pi * s / segs) + pi / 8.0
            ring.append(len(verts))
            verts.append((rad * cos(ang), rad * sin(ang), z))
        rings.append(ring)
    for k in range(len(rings) - 1):
        r0, r1 = rings[k], rings[k + 1]
        for s in range(segs):
            ns = (s + 1) % segs
            faces.append((r0[s], r0[ns], r1[ns], r1[s]))
    _link_uv_mesh("StoneCurb", verts, faces, curb_mat)

    s_verts = [(0.0, 0.0, 0.20)]
    s_rings = []
    for rad, z in [(0.38, 0.18), (r_inner + 0.01, 0.14)]:
        ring = []
        for s in range(segs):
            ang = (2.0 * pi * s / segs) + pi / 8.0
            ring.append(len(s_verts))
            s_verts.append((rad * cos(ang), rad * sin(ang), z))
        s_rings.append(ring)
    s_faces = []
    for s in range(segs):
        ns = (s + 1) % segs
        s_faces.append((0, s_rings[0][s], s_rings[0][ns]))
        s_faces.append((s_rings[0][s], s_rings[1][s], s_rings[1][ns], s_rings[0][ns]))
    _link_uv_mesh("CurbSoil", s_verts, s_faces, soil, smooth=True)

    rng_stone = random.Random(12)
    for i in range(6):
        ang = i * 1.08 + 0.4
        rad = rng_stone.uniform(0.42, 0.56)
        bpy.ops.mesh.primitive_ico_sphere_add(
            subdivisions=1, radius=rng_stone.uniform(0.06, 0.10), location=(cos(ang) * rad, sin(ang) * rad, 0.16)
        )
        pebble = bpy.context.object
        pebble.name = f"CurbStone_{i}"
        pebble.scale = (1.2, 0.9, 0.55)
        pebble.rotation_euler = (0, 0, rng_stone.uniform(0, 3.14))
        pebble.data.materials.append(stone if i % 2 == 0 else moss_mat)

    # Trunk, root flares, primary boughs & secondary twigs
    trunk_pts = [(0.0, 0.0, 0.14), (0.03, -0.02, 0.65), (-0.04, 0.03, 1.35), (0.02, 0.02, 2.05), (0.04, -0.02, 2.55)]
    _build_uv_tube("Trunk", trunk_pts, [0.35, 0.25, 0.21, 0.18, 0.14], bark_mat, segments=12, v_start=0.0, v_end=1.0)

    for k in range(5):
        ang = k * (2.0 * pi / 5.0) + 0.25
        ca, sa = cos(ang), sin(ang)
        pts = [(ca * 0.18, sa * 0.18, 0.62), (ca * 0.34, sa * 0.34, 0.32), (ca * 0.54, sa * 0.54, 0.16), (ca * 0.64, sa * 0.64, 0.10)]
        _build_uv_tube(f"Root_{k}", pts, [0.13, 0.105, 0.07, 0.03], bark_mat, segments=8, v_start=0.25, v_end=0.0)

    boughs = [
        ([(0.02, 0.0, 2.08), (0.55, 0.25, 2.75), (1.18, 0.42, 3.38)], [0.13, 0.095, 0.055]),
        ([(0.0, 0.02, 2.15), (-0.52, 0.34, 2.82), (-1.15, 0.58, 3.45)], [0.13, 0.095, 0.055]),
        ([(0.02, -0.02, 2.22), (-0.28, -0.58, 2.84), (-0.65, -1.16, 3.36)], [0.12, 0.09, 0.05]),
        ([(0.03, -0.02, 2.28), (0.48, -0.52, 2.92), (0.95, -0.96, 3.52)], [0.12, 0.09, 0.05]),
        ([(0.03, 0.0, 2.45), (-0.06, 0.42, 3.25), (0.04, 0.18, 4.15)], [0.13, 0.09, 0.05]),
    ]
    for idx, (pts, rads) in enumerate(boughs):
        _build_uv_tube(f"Bough_{idx}", pts, rads, bark_mat, segments=8, v_start=0.35, v_end=0.95)
        p_mid, p_tip = Vector(pts[1]), Vector(pts[2])
        side_dir = Vector((-(p_tip.y - p_mid.y), p_tip.x - p_mid.x, 0.5)).normalized()
        sub_pts = [
            tuple(p_mid),
            tuple(p_mid + (p_tip - p_mid) * 0.45 + side_dir * 0.32 + Vector((0, 0, 0.35))),
            tuple(p_mid + (p_tip - p_mid) * 0.75 + side_dir * 0.58 + Vector((0, 0, 0.65))),
        ]
        _build_uv_tube(f"Twig_{idx}", sub_pts, [0.068, 0.045, 0.025], bark_mat, segments=6, v_start=0.5, v_end=0.95)

    # Compact inner shadow core + 3-tier arched leaf cluster cards with spherical normals
    canopy_center = Vector((0.0, 0.0, 3.95))
    for i, (loc, sc) in enumerate([
        ((0.0, 0.0, 4.05), (0.52, 0.52, 0.42)),
        ((0.45, 0.15, 3.85), (0.34, 0.34, 0.28)),
        ((-0.45, 0.18, 3.88), (0.34, 0.34, 0.28)),
        ((0.0, -0.45, 3.85), (0.34, 0.34, 0.28)),
        ((0.0, 0.0, 4.55), (0.38, 0.38, 0.30)),
    ]):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0, location=loc)
        cobj = bpy.context.object
        cobj.name = f"ShadowCore_{i}"
        cobj.scale = sc
        for poly in cobj.data.polygons:
            poly.use_smooth = True
        cobj.data.materials.append(core_mat)

    UV_DENSE = (0.01, 0.51, 0.49, 0.99)
    UV_AIRY = (0.51, 0.51, 0.99, 0.99)
    UV_BLOSSOM = (0.01, 0.01, 0.49, 0.49)
    UV_HANG = (0.51, 0.01, 0.99, 0.49)
    clusters = [
        ((1.22, 0.34, 3.24), 0.92, "shadow", [UV_DENSE, UV_HANG]),
        ((-1.20, 0.42, 3.30), 0.94, "shadow", [UV_DENSE, UV_HANG]),
        ((-0.54, -1.18, 3.20), 0.92, "shadow", [UV_DENSE, UV_HANG]),
        ((0.84, -1.04, 3.26), 0.90, "shadow", [UV_DENSE, UV_HANG]),
        ((0.10, 1.18, 3.32), 0.92, "shadow", [UV_DENSE, UV_HANG]),
        ((0.02, -0.08, 3.42), 0.96, "shadow", [UV_DENSE]),
        ((0.68, 0.78, 3.46), 0.85, "shadow", [UV_DENSE, UV_HANG]),
        ((-0.68, -0.78, 3.44), 0.85, "shadow", [UV_DENSE, UV_HANG]),
        ((1.24, -0.26, 3.88), 0.94, "mid", [UV_DENSE, UV_AIRY]),
        ((-1.20, -0.16, 3.94), 0.94, "mid", [UV_DENSE, UV_AIRY]),
        ((0.76, 0.94, 4.00), 0.92, "mid", [UV_DENSE, UV_AIRY]),
        ((-0.74, 0.96, 4.04), 0.92, "mid", [UV_DENSE, UV_AIRY]),
        ((0.08, -1.08, 3.94), 0.92, "mid", [UV_DENSE, UV_AIRY, UV_BLOSSOM]),
        ((1.44, 0.22, 3.68), 0.80, "mid", [UV_AIRY, UV_HANG]),
        ((-1.42, 0.28, 3.74), 0.80, "mid", [UV_AIRY, UV_HANG]),
        ((0.92, 0.56, 4.18), 0.86, "mid", [UV_DENSE, UV_BLOSSOM]),
        ((-0.90, -0.58, 4.12), 0.86, "mid", [UV_DENSE, UV_BLOSSOM]),
        ((0.0, 0.04, 4.24), 0.98, "mid", [UV_DENSE]),
        ((0.72, 0.26, 4.68), 0.84, "sun", [UV_BLOSSOM, UV_AIRY]),
        ((-0.74, 0.18, 4.74), 0.84, "sun", [UV_BLOSSOM, UV_AIRY]),
        ((-0.18, -0.72, 4.62), 0.84, "sun", [UV_BLOSSOM, UV_DENSE]),
        ((0.22, 0.68, 4.76), 0.82, "sun", [UV_AIRY, UV_DENSE]),
        ((0.88, -0.46, 4.42), 0.76, "sun", [UV_BLOSSOM, UV_AIRY]),
        ((-0.84, -0.44, 4.46), 0.76, "sun", [UV_BLOSSOM, UV_AIRY]),
        ((0.36, -0.28, 5.02), 0.76, "sun", [UV_BLOSSOM, UV_DENSE]),
        ((-0.36, 0.28, 5.06), 0.76, "sun", [UV_BLOSSOM, UV_DENSE]),
        ((0.0, 0.0, 5.22), 0.82, "sun", [UV_BLOSSOM, UV_DENSE]),
    ]

    rng_leaf = random.Random(42)
    buckets = {"shadow": ([], [], [], []), "mid": ([], [], [], []), "sun": ([], [], [], [])}
    for loc, rad, tier, uv_pool in clusters:
        cx, cy, cz = loc
        b_verts, b_faces, b_uvs, b_norms = buckets[tier]
        base_yaw = rng_leaf.uniform(0, pi)
        for k in range(3):
            yaw = base_yaw + k * (2.0 * pi / 3.0) + rng_leaf.uniform(-0.18, 0.18)
            tilt = rng_leaf.uniform(0.55, 0.88)
            roll = rng_leaf.uniform(-0.16, 0.16)
            w = rad * rng_leaf.uniform(1.28, 1.44)
            h = rad * rng_leaf.uniform(1.08, 1.24)
            _add_arched_leaf_card(
                b_verts, b_faces, b_uvs, b_norms,
                (cx + rng_leaf.uniform(-0.08, 0.08), cy + rng_leaf.uniform(-0.08, 0.08), cz + rng_leaf.uniform(-0.05, 0.05)),
                (tilt, roll, yaw),
                w, h, rng_leaf.choice(uv_pool), canopy_center, arch=0.22,
            )
        _add_arched_leaf_card(
            b_verts, b_faces, b_uvs, b_norms,
            (cx, cy, cz + rad * 0.22),
            (rng_leaf.uniform(-0.28, 0.28), rng_leaf.uniform(-0.28, 0.28), rng_leaf.uniform(0, 2 * pi)),
            rad * 1.28, rad * 1.20, rng_leaf.choice(uv_pool), canopy_center, arch=0.24,
        )

    for tier, mat in [("shadow", leaf_shadow_mat), ("mid", leaf_mid_mat), ("sun", leaf_sun_mat)]:
        t_verts, t_faces, t_uvs, t_norms = buckets[tier]
        _link_uv_mesh(f"Leaves_{tier}", t_verts, t_faces, mat, uvs=t_uvs, smooth=True, custom_normals=t_norms)

    # Export without joining leaf cards to preserve custom spherical split normals
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(OUTPUT / "broadleaf_tree.glb"),
        export_format="GLB",
        use_selection=True,
        use_active_scene=True,
        export_yup=True,
        export_cameras=False,
        export_lights=False,
        export_normals=True,
        export_texcoords=True,
        export_apply=True,
    )
    print("CITY_ASSET: broadleaf_tree (HD-2D v1)")


if _wants_terraced_kit():
    build_terraced_kit()
    raise SystemExit(0)

def _export_foliage_glb(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(OUTPUT / f"{name}.glb"),
        export_format="GLB",
        use_selection=True,
        use_active_scene=True,
        export_yup=True,
        export_cameras=False,
        export_lights=False,
        export_normals=True,
        export_texcoords=True,
        export_apply=True,
    )
    print(f"CITY_ASSET: {name} (HD-2D v1)")


def _add_palm_frond_mesh(verts, faces, uvs, normals, base_pos, yaw, pitch, length, width, droop, canopy_center):
    segs = 6
    base_idx = len(verts)
    ca, sa = cos(yaw), sin(yaw)
    fwd = Vector((ca, sa, 0.0))
    side = Vector((-sa, ca, 0.0))
    for i in range(segs + 1):
        t = i / segs
        r = length * t
        z_off = length * (pitch * t - droop * (t * t))
        spine = Vector(base_pos) + fwd * r + Vector((0.0, 0.0, z_off))
        half_w = width * 0.5
        v_fold = half_w * 0.20 * (1.0 - 0.5 * t)
        pts = [
            spine - side * half_w - Vector((0.0, 0.0, v_fold)),
            spine + Vector((0.0, 0.0, v_fold * 0.4)),
            spine + side * half_w - Vector((0.0, 0.0, v_fold)),
        ]
        for p, v_uv in zip(pts, (0.0, 0.5, 1.0)):
            verts.append(tuple(p))
            uvs.append((0.02 + t * 0.96, v_uv))
            normals.append(tuple((p - canopy_center + Vector((0, 0, 0.6))).normalized()))
    for i in range(segs):
        r0 = base_idx + i * 3
        r1 = r0 + 3
        faces.append((r0, r0 + 1, r1 + 1, r1))
        faces.append((r0 + 1, r0 + 2, r1 + 2, r1 + 1))


def build_cypress():
    """Build approved HD-2D flame-shaped cypress in carved stone pot."""
    new_scene("cypress")
    mat_dir = ROOT / "assets" / "materials"
    pot_stone = surface("TerraceStone", (0.62, 0.56, 0.46), roughness=0.80)
    pot_trim = surface("TerraceTrim", (0.74, 0.68, 0.57), roughness=0.68)
    core_mat = surface("CypressCore", (0.05, 0.11, 0.085), roughness=0.88)
    bark_mat = _make_broadleaf_textured_mat("BroadleafBark", mat_dir / "broadleaf_bark.png", roughness=0.85)
    cyp_shadow = _make_broadleaf_textured_mat("CypressShadow", mat_dir / "cypress_atlas.png", tint=(0.48, 0.66, 0.58), alpha_clip=True, roughness=0.84)
    cyp_mid = _make_broadleaf_textured_mat("CypressMid", mat_dir / "cypress_atlas.png", tint=(0.74, 0.86, 0.64), alpha_clip=True, roughness=0.78)
    cyp_sun = _make_broadleaf_textured_mat("CypressSun", mat_dir / "cypress_atlas.png", tint=(0.94, 1.00, 0.72), alpha_clip=True, roughness=0.72)

    lathe("CypressPotBody", [(0.0, 0.0), (0.64, 0.0), (0.66, 0.12), (0.60, 0.14), (0.60, 0.42), (0.50, 0.42)], pot_stone, segments=16)
    lathe("CypressPotRim", [(0.50, 0.41), (0.66, 0.41), (0.68, 0.49), (0.52, 0.49), (0.52, 0.41)], pot_trim, segments=16)
    lathe("CypressSoil", [(0.0, 0.44), (0.30, 0.43), (0.53, 0.40)], soil, segments=14, smooth=True)
    _build_uv_tube("CypressTrunk", [(0.0, 0.0, 0.40), (0.01, 0.0, 1.10), (0.0, 0.0, 1.95)], [0.16, 0.12, 0.08], bark_mat, segments=10)
    lathe("CypressCore", [(0.0, 1.35), (0.24, 1.70), (0.26, 2.35), (0.20, 3.05), (0.10, 3.75), (0.0, 4.10)], core_mat, segments=10, smooth=True)

    UV_DENSE, UV_AIRY = (0.01, 0.51, 0.49, 0.99), (0.51, 0.51, 0.99, 0.99)
    UV_TIP, UV_SKIRT = (0.01, 0.01, 0.49, 0.49), (0.51, 0.01, 0.99, 0.49)
    buckets = {"shadow": ([], [], [], []), "mid": ([], [], [], []), "sun": ([], [], [], [])}
    rng = random.Random(202)
    for z, rad, cw, ch, n_cards, tier_name, uv_pool in [
        (1.48, 0.30, 1.15, 1.18, 7, "shadow", [UV_SKIRT, UV_DENSE]),
        (1.96, 0.34, 1.12, 1.22, 7, "shadow", [UV_DENSE, UV_SKIRT]),
        (2.44, 0.30, 1.06, 1.18, 7, "mid", [UV_DENSE, UV_AIRY]),
        (2.94, 0.24, 0.96, 1.14, 6, "mid", [UV_DENSE, UV_AIRY]),
        (3.44, 0.18, 0.82, 1.06, 6, "sun", [UV_DENSE, UV_AIRY]),
        (3.90, 0.11, 0.64, 0.96, 5, "sun", [UV_TIP, UV_DENSE]),
    ]:
        verts, faces, uvs, norms = buckets[tier_name]
        phase = z * 1.7
        for i in range(n_cards):
            ang = phase + i * (2.0 * pi / n_cards) + rng.uniform(-0.12, 0.12)
            _add_arched_leaf_card(
                verts, faces, uvs, norms,
                (cos(ang) * rad, sin(ang) * rad, z + rng.uniform(-0.05, 0.05)),
                (1.38 + rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08), ang - pi * 0.5),
                cw, ch, rng.choice(uv_pool), Vector((0.0, 0.0, z - 0.18)), arch=0.20,
            )
    m_verts, m_faces, m_uvs, m_norms = buckets["mid"]
    for z_mid, w_mid in [(2.2, 1.05), (3.1, 0.86)]:
        for k in range(3):
            _add_arched_leaf_card(m_verts, m_faces, m_uvs, m_norms, (0.0, 0.0, z_mid), (pi * 0.5, 0.0, k * (pi / 3.0)), w_mid, w_mid * 1.15, UV_DENSE, Vector((0.0, 0.0, z_mid - 0.2)), arch=0.14)
    s_verts, s_faces, s_uvs, s_norms = buckets["sun"]
    for k in range(3):
        _add_arched_leaf_card(s_verts, s_faces, s_uvs, s_norms, (0.0, 0.0, 4.40), (pi * 0.5, 0.0, k * (pi / 3.0) + 0.3), 0.62, 1.08, UV_TIP, Vector((0.0, 0.0, 4.1)), arch=0.10)
    for tier_name, mat in [("shadow", cyp_shadow), ("mid", cyp_mid), ("sun", cyp_sun)]:
        v, f, u, n = buckets[tier_name]
        _link_uv_mesh(f"CypressLeaves_{tier_name}", v, f, mat, uvs=u, smooth=True, custom_normals=n)
    _export_foliage_glb("cypress")


def build_stone_planter():
    """Build approved HD-2D 1.5m stone planter with violet and cream blossoms."""
    new_scene("stone_planter")
    mat_dir = ROOT / "assets" / "materials"
    p_stone = surface("TerraceStone", (0.62, 0.56, 0.46), roughness=0.80)
    p_trim = surface("TerraceTrim", (0.74, 0.68, 0.57), roughness=0.68)
    core_mat = surface("PlanterCore", (0.05, 0.11, 0.085), roughness=0.88)
    pl_shadow = _make_broadleaf_textured_mat("PlanterShadow", mat_dir / "planter_atlas.png", tint=(0.56, 0.72, 0.62), alpha_clip=True, roughness=0.84)
    pl_mid = _make_broadleaf_textured_mat("PlanterMid", mat_dir / "planter_atlas.png", tint=(0.86, 0.92, 0.74), alpha_clip=True, roughness=0.76)
    pl_sun = _make_broadleaf_textured_mat("PlanterSun", mat_dir / "planter_atlas.png", tint=(1.00, 1.00, 0.86), alpha_clip=True, roughness=0.72)

    cube("PlanterPlinth", (0, 0, 0.05), (1.50, 1.50, 0.10), p_stone, bevel=0.016)
    cube("PlanterBody", (0, 0, 0.25), (1.38, 1.38, 0.30), p_stone, bevel=0.018)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cube(f"Pilaster_{sx}_{sy}", (sx * 0.63, sy * 0.63, 0.26), (0.20, 0.20, 0.34), p_stone, bevel=0.015)
    for sy in (-1, 1):
        cube(f"RimFB_{sy}", (0, sy * 0.65, 0.45), (1.50, 0.18, 0.085), p_trim, bevel=0.015)
    for sx in (-1, 1):
        cube(f"RimLR_{sx}", (sx * 0.65, 0, 0.45), (0.18, 1.14, 0.085), p_trim, bevel=0.015)
    cube("PlanterSoil", (0, 0, 0.41), (1.16, 1.16, 0.06), soil, bevel=0.0)

    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0, location=(0.0, 0.0, 0.62))
    core = bpy.context.object
    core.name = "PlanterCore"
    core.scale = (0.36, 0.36, 0.18)
    for p in core.data.polygons:
        p.use_smooth = True
    core.data.materials.append(core_mat)

    UV_SHRUB, UV_VIOLET = (0.01, 0.51, 0.49, 0.99), (0.51, 0.51, 0.99, 0.99)
    UV_CREAM, UV_HANG = (0.01, 0.01, 0.49, 0.49), (0.51, 0.01, 0.99, 0.49)
    shrub_center = Vector((0.0, 0.0, 0.55))
    buckets = {"shadow": ([], [], [], []), "mid": ([], [], [], []), "sun": ([], [], [], [])}
    rng = random.Random(303)
    for loc, rad, tier, uv_pool in [
        ((-0.34, -0.32, 0.62), 0.46, "shadow", [UV_SHRUB]),
        ((0.34, -0.30, 0.62), 0.46, "shadow", [UV_SHRUB]),
        ((-0.32, 0.32, 0.64), 0.46, "shadow", [UV_SHRUB]),
        ((0.32, 0.32, 0.64), 0.46, "shadow", [UV_SHRUB]),
        ((-0.26, -0.18, 0.72), 0.48, "mid", [UV_VIOLET, UV_SHRUB]),
        ((0.28, -0.20, 0.74), 0.48, "mid", [UV_CREAM, UV_VIOLET]),
        ((0.0, 0.26, 0.76), 0.48, "mid", [UV_VIOLET, UV_SHRUB]),
        ((-0.06, -0.02, 0.86), 0.52, "sun", [UV_VIOLET, UV_CREAM]),
        ((0.18, 0.08, 0.84), 0.44, "sun", [UV_CREAM, UV_VIOLET]),
    ]:
        verts, faces, uvs, norms = buckets[tier]
        cx, cy, cz = loc
        base_yaw = rng.uniform(0, pi)
        for k in range(3):
            yaw = base_yaw + k * (2.0 * pi / 3.0) + rng.uniform(-0.15, 0.15)
            _add_arched_leaf_card(verts, faces, uvs, norms, (cx, cy, cz), (rng.uniform(0.55, 0.88), rng.uniform(-0.14, 0.14), yaw), rad * 1.32, rad * 1.08, rng.choice(uv_pool), shrub_center, arch=0.18)
        _add_arched_leaf_card(verts, faces, uvs, norms, (cx, cy, cz + rad * 0.22), (rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), rng.uniform(0, 2 * pi)), rad * 1.25, rad * 1.18, rng.choice(uv_pool), shrub_center, arch=0.22)
    m_verts, m_faces, m_uvs, m_norms = buckets["mid"]
    for side_ang in (0.0, pi * 0.5, pi, 1.5 * pi):
        _add_arched_leaf_card(m_verts, m_faces, m_uvs, m_norms, (cos(side_ang) * 0.66, sin(side_ang) * 0.66, 0.44), (1.18, 0.0, side_ang - pi * 0.5), 0.52, 0.42, UV_HANG, shrub_center, arch=0.14)
    for tier, mat in [("shadow", pl_shadow), ("mid", pl_mid), ("sun", pl_sun)]:
        v, f, u, n = buckets[tier]
        _link_uv_mesh(f"PlanterLeaves_{tier}", v, f, mat, uvs=u, smooth=True, custom_normals=n)
    _export_foliage_glb("stone_planter")


def build_coconut_palm():
    """Build approved HD-2D curved coconut palm with ringed bark and arching alpha fronds."""
    new_scene("coconut_palm")
    mat_dir = ROOT / "assets" / "materials"
    coconut_mat = surface("CoconutShell", (0.20, 0.12, 0.07), roughness=0.68)
    palm_bark_mat = _make_broadleaf_textured_mat("PalmBark", mat_dir / "palm_bark.png", roughness=0.86)
    frond_mid_mat = _make_broadleaf_textured_mat("PalmFrondMid", mat_dir / "palm_frond.png", tint=(0.78, 0.88, 0.62), alpha_clip=True, roughness=0.76)
    frond_sun_mat = _make_broadleaf_textured_mat("PalmFrondSun", mat_dir / "palm_frond.png", tint=(0.98, 1.00, 0.72), alpha_clip=True, roughness=0.72)

    lathe("PalmSoilMound", [(0.0, 0.14), (0.36, 0.10), (0.54, 0.0)], soil, segments=12, smooth=True)
    for k in range(5):
        ang = k * (2.0 * pi / 5.0) + 0.3
        ca, sa = cos(ang), sin(ang)
        _build_uv_tube(f"PalmRoot_{k}", [(ca * 0.14, sa * 0.14, 0.34), (ca * 0.34, sa * 0.34, 0.12), (ca * 0.46, sa * 0.46, 0.02)], [0.08, 0.055, 0.025], palm_bark_mat, segments=7, v_start=0.2, v_end=0.0)
    trunk_pts = [(0.0, 0.0, 0.0), (0.04, 0.01, 0.85), (0.11, 0.02, 1.75), (0.22, 0.03, 2.65), (0.34, 0.02, 3.45), (0.42, 0.02, 4.18)]
    _build_uv_tube("PalmTrunk", trunk_pts, [0.25, 0.21, 0.185, 0.165, 0.145, 0.12], palm_bark_mat, segments=12, v_start=0.0, v_end=3.2)

    crown_pt = Vector((0.42, 0.02, 4.18))
    for nut in range(3):
        ang = nut * (2.0 * pi / 3.0) + 0.5
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=7, radius=0.14, location=(crown_pt.x + cos(ang) * 0.17, crown_pt.y + sin(ang) * 0.17, 4.02))
        c = bpy.context.object
        c.name = f"Coconut_{nut}"
        c.scale = (0.95, 0.90, 1.15)
        for p in c.data.polygons:
            p.use_smooth = True
        c.data.materials.append(coconut_mat)

    mid_buf, sun_buf = ([], [], [], []), ([], [], [], [])
    rng = random.Random(505)
    for i in range(7):
        _add_palm_frond_mesh(*mid_buf, crown_pt + Vector((0, 0, -0.02)), i * (2.0 * pi / 7.0) + rng.uniform(-0.1, 0.1), 0.38 + rng.uniform(-0.06, 0.06), 2.15 + rng.uniform(-0.12, 0.15), 1.22, 0.72, crown_pt)
    for i in range(5):
        _add_palm_frond_mesh(*sun_buf, crown_pt + Vector((0, 0, 0.06)), i * (2.0 * pi / 5.0) + 0.35 + rng.uniform(-0.1, 0.1), 0.68 + rng.uniform(-0.06, 0.08), 1.82 + rng.uniform(-0.10, 0.12), 1.10, 0.62, crown_pt)
    _link_uv_mesh("PalmFronds_mid", mid_buf[0], mid_buf[1], frond_mid_mat, uvs=mid_buf[2], smooth=True, custom_normals=mid_buf[3])
    _link_uv_mesh("PalmFronds_sun", sun_buf[0], sun_buf[1], frond_sun_mat, uvs=sun_buf[2], smooth=True, custom_normals=sun_buf[3])
    _export_foliage_glb("coconut_palm")


if _wants_broadleaf():
    build_broadleaf_tree()
    raise SystemExit(0)

if _wants_foliage_kit():
    build_cypress()
    build_stone_planter()
    build_coconut_palm()
    raise SystemExit(0)


for variant, height in [("townhouse", 4.6), ("cottage", 3.4), ("inn", 5.6)]:
    new_scene(variant)
    cube("Foundation", (0, 0, 0.3), (5.2, 4.4, 0.6), stone)
    cube("Plinth cap", (0, 0, 0.62), (5.32, 4.52, 0.08), limestone_trim, 0.015)
    cube("Plaster", (0, 0, height / 2 + 0.3), (5, 4, height), plaster)
    mid_level = height * 0.52
    for level in (0.68, mid_level, height + 0.3):
        cube("Front beam", (0, -2.04, level), (5.12, 0.14, 0.17), wood)
        cube("Back beam", (0, 2.04, level), (5.12, 0.14, 0.17), wood)
        for side in (-1, 1):
            cube("Side beam", (side * 2.54, 0, level), (0.14, 4.14, 0.17), wood)
    for x in (-2.45, -0.85, 0.85, 2.45):
        cube("Upright", (x, -2.05, height / 2 + 0.3), (0.13, 0.15, height), wood)
        cube("Back upright", (x, 2.05, height / 2 + 0.3), (0.13, 0.15, height), wood)
    for side in (-1, 1):
        cube("Side upright", (side * 2.54, 0, height / 2 + 0.3), (0.14, 0.14, height), wood)
        # Sparse diagonal braces kept clear of shuttered side windows
        upper_top = height + 0.24
        upper_mid = mid_level + 0.08
        if upper_top - upper_mid > 1.0:
            brace_yz("Side brace", side * 2.54, (-1.90, 0.76), (-1.15, mid_level - 0.08), 0.1, 0.11, wood)
            brace_yz("Side brace", side * 2.54, (1.90, 0.76), (1.15, mid_level - 0.08), 0.1, 0.11, wood)
            if variant != "cottage":
                side_window(side, -0.98, (upper_mid + upper_top) * 0.52)
                side_window(side, 0.98, (upper_mid + upper_top) * 0.52)
        else:
            brace_yz("Side brace", side * 2.54, (-1.92, 0.76), (-1.38, mid_level - 0.06), 0.09, 0.11, wood)
            brace_yz("Side brace", side * 2.54, (1.92, 0.76), (1.38, mid_level - 0.06), 0.09, 0.11, wood)
            side_window(side, 0.0, 1.95)
    for x in (-2.48, 2.48):
        for y in (-2, 2):
            cube("Corner timber", (x, y, height / 2 + 0.3), (0.22, 0.22, height), wood)
    # Recessed paneled ground-level door with pitched timber hood
    cube("Door frame", (0, -2.08, 1.08), (1.36, 0.16, 2.16), wood, 0.015)
    cube("Door", (0, -2.11, 1.05), (1.13, 0.14, 2.1), wood, 0.01)
    for sx in (-1, 1):
        cube("Door stone pier", (sx * 0.78, -2.13, 1.13), (0.24, 0.32, 2.26), limestone_trim, 0.025)
        cube("Door pier foot", (sx * 0.78, -2.17, 0.18), (0.38, 0.4, 0.28), stone, 0.02)
        cube("Door pier capital", (sx * 0.78, -2.17, 2.3), (0.4, 0.42, 0.24), limestone_trim, 0.02)
    cube("Door stone arch lintel", (0, -2.16, 2.35), (1.95, 0.4, 0.25), limestone_trim, 0.025)
    for pz in (0.62, 1.48):
        cube("Door panel", (-0.25, -2.18, pz), (0.36, 0.035, 0.62), wood, 0.008)
        cube("Door panel", (0.25, -2.18, pz), (0.36, 0.035, 0.62), wood, 0.008)
    for hz in (0.55, 1.55):
        cube("Door hinge", (-0.34, -2.2, hz), (0.38, 0.03, 0.055), iron, 0)
    cube("Door handle", (0.39, -2.22, 1.02), (0.06, 0.08, 0.12), brass, 0.01)
    cube("Door lintel", (0, -2.17, 2.19), (1.46, 0.28, 0.17), limestone_trim, 0.02)
    cube("Door hood", (0, -2.33, 2.38), (1.58, 0.58, 0.09), roof, 0.012, rotation=(0.35, 0, 0))
    for sx in (-1, 1):
        brace_yz("Door hood bracket", sx * 0.62, (-2.08, 2.02), (-2.42, 2.32), 0.08, 0.09, wood)
    for x in (-1.65, 1.65):
        window(x, 1.6, shutters=True, flowerbox=(variant != "cottage"))
        if height > 4:
            window(x, height - 0.62, shutters=True, flowerbox=(variant == "inn"))
    if variant == "inn":
        window(0, height - 0.62, shutters=True)
    # Gable and overhanging sloped slate roofs with outward normals
    eave = height + 0.3
    ridge = eave + 1.75
    gable_h = ridge - eave
    geometry(
        "Gable",
        [(-2.5, -2, eave), (2.5, -2, eave), (0, -2, ridge), (-2.5, 2, eave), (2.5, 2, eave), (0, 2, ridge)],
        [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (0, 2, 5, 3), (1, 4, 5, 2)],
        plaster,
    )
    for gy in (-2.04, 2.04):
        cube("Gable king post", (0, gy, eave + gable_h * 0.48), (0.14, 0.14, gable_h * 0.94), wood, 0.012)
        tie_z = eave + gable_h * 0.44
        cube("Gable tie", (0, gy, tie_z), (2.55, 0.13, 0.12), wood, 0.012)
        brace_xz("Gable strut", (-1.18, eave + 0.08), (-0.12, tie_z + 0.56), gy, 0.1, 0.12, wood)
        brace_xz("Gable strut", (1.18, eave + 0.08), (0.12, tie_z + 0.56), gy, 0.1, 0.12, wood)
    slope = atan2(gable_h, 2.8)
    for side in (-1, 1):
        panel = cube("Slate roof substrate", (side * 1.4, 0, eave + gable_h * 0.5), (3.34, 4.78, 0.2), roof, 0.015)
        panel.rotation_euler.y = side * slope
        for row in range(8):
            x = side * (0.22 + row * 0.36)
            z = ridge - abs(x) * gable_h / 2.8 + 0.13
            for col in range(7):
                y = -2.0 + col * 0.64 + (0.32 if row % 2 else 0.0)
                tile = cube("Raised slate shingle", (x, y, z), (0.34, 0.7, 0.075), roof, 0.025)
                tile.rotation_euler.y = side * slope
        # Bargeboards framing front and back gables
        for by in (-2.38, 2.38):
            barge = cube("Bargeboard", (side * 1.42, by, eave + gable_h * 0.5 - 0.03), (3.38, 0.11, 0.24), wood, 0.012)
            barge.rotation_euler.y = side * slope
        # Eaves rafter tails along the roof overhang
        for ry in (-1.9, -0.95, 0.0, 0.95, 1.9):
            cube("Rafter tail", (side * 2.66, ry, eave + 0.02), (0.34, 0.1, 0.11), wood, 0.01, rotation=(0, side * slope, 0))
    # Projecting purlin beam ends on gable ends
    for gy in (-2.18, 2.18):
        for px, pz in ((-1.35, eave + gable_h * 0.45), (1.35, eave + gable_h * 0.45), (0.0, ridge - 0.14)):
            cube("Purlin end", (px, gy, pz), (0.14, 0.32, 0.14), wood, 0.012)
    cube("Ridge cap", (0, 0, ridge + 0.08), (0.22, 4.9, 0.18), roof, 0.02)
    for fy in (-2.35, 2.35):
        cube("Ridge finial", (0, fy, ridge + 0.26), (0.1, 0.1, 0.24), wood, 0.01)
    cube("Chimney", (1.55, 0.9, ridge - 0.18), (0.58, 0.62, 1.65), stone, 0.02)
    cube("Chimney cap", (1.55, 0.9, ridge + 0.68), (0.76, 0.8, 0.16), limestone_trim, 0.02)
    cylinder("Chimney pot", (1.55, 0.9, ridge + 0.9), 0.13, 0.3, iron, 10)
    for course in range(5):
        z = ridge - 0.72 + course * 0.27
        for face in (-1, 1):
            cube("Chimney masonry course", (1.55 + face * 0.296, 0.9, z), (0.025, 0.54, 0.045), limestone_trim, 0.004)
            cube("Chimney masonry course", (1.55, 0.9 + face * 0.316, z), (0.54, 0.025, 0.045), limestone_trim, 0.004)
    save_asset(variant)

new_scene("market_stall")
slope_x = 0.24
# Taller back posts, lower front posts supporting pitched burgundy/cream canopy
for x in (-1.2, 1.2):
    cube("Front post", (x, -0.75, 1.15), (0.12, 0.12, 2.3), wood, 0.012)
    cube("Back post", (x, 0.75, 1.33), (0.12, 0.12, 2.66), wood, 0.012)
    cube("Canopy rafter", (x, 0, 2.43), (0.1, 2.32, 0.1), wood, 0.01, rotation=(slope_x, 0, 0))
    brace_yz("Post brace", x, (-0.75, 1.88), (-0.34, 2.32), 0.075, 0.085, wood)
    brace_yz("Post brace", x, (0.75, 2.22), (0.34, 2.52), 0.075, 0.085, wood)
cube("Front rail", (0, -0.75, 2.18), (2.52, 0.09, 0.1), wood, 0.01)
cube("Back rail", (0, 0.75, 2.54), (2.52, 0.09, 0.1), wood, 0.01)
# Paneled counter base and counter top within 2.6m x 1.6m footprint
cube("Counter base", (0, 0, 0.38), (2.42, 1.44, 0.76), wood, 0.015)
for x in (-0.82, 0.0, 0.82):
    cube("Counter panel", (x, -0.73, 0.4), (0.64, 0.04, 0.56), wood, 0.008)
cube("Counter top", (0, 0, 0.82), (2.6, 1.6, 0.14), wood, 0.018)
# Draped cream linen runner cloth on front counter edge
cube("Runner top", (0, -0.25, 0.90), (0.72, 1.12, 0.025), cream, 0.005)
cube("Runner drape", (0, -0.815, 0.61), (0.72, 0.03, 0.58), cream, 0.006)
cube("Runner hem", (0, -0.82, 0.34), (0.72, 0.032, 0.045), red, 0)
# Muted burgundy & cream striped canopy with scalloped hems
for index in range(8):
    sx = -1.4 + index * 0.4
    stripe_mat = red if index % 2 else cream
    cube("Striped awning", (sx, 0, 2.48), (0.4, 2.34, 0.075), stripe_mat, 0, rotation=(slope_x, 0, 0))
    scalloped_valance("Front scallop", sx, -1.135, 2.20, 0.4, 0.11, 0.13, stripe_mat, thickness=0.038, segs=6)
    scalloped_valance("Back scallop", sx, 1.135, 2.74, 0.4, 0.08, 0.09, stripe_mat, thickness=0.035, segs=5)
# Side hanging brass-toned iron lantern on right front post
cube("Lantern hook", (1.35, -0.78, 2.02), (0.28, 0.05, 0.05), iron, 0.005)
cube("Stall glass", (1.44, -0.78, 1.82), (0.18, 0.18, 0.24), glass, 0.01)
cube("Stall cap", (1.44, -0.78, 1.96), (0.24, 0.24, 0.06), iron, 0.01)
cube("Stall foot", (1.44, -0.78, 1.68), (0.22, 0.22, 0.045), iron, 0.008)
# Produce crates, apples, jars
for x in (-0.8, 0.8):
    tilt = 0.16 if x < 0 else 0.0
    crate_z = 1.02 if x < 0 else 1.0
    cube("Produce crate", (x, -0.08, crate_z), (0.68, 0.78, 0.26), wood, 0.012, rotation=(tilt, 0, 0))
    for dy in (-0.2, 0.04, 0.24):
        for dx in (-0.18, 0.0, 0.18):
            item_mat = produce if x < 0 else (leaves_light if (dx == 0 and dy == 0.04) else produce)
            foliage_puff(
                "Produce item",
                (x + dx, -0.08 + dy, 1.19 + (dy * 0.12 if x < 0 else 0.0)),
                (0.11, 0.11, 0.095),
                item_mat,
                phase=x + dx * 3.0 + dy * 5.0,
                subdivisions=1,
                jitter=0.08,
            )
cylinder("Market jar", (-0.12, -0.1, 1.04), 0.11, 0.3, limestone_trim, 12)
cylinder("Market bottle", (0.14, -0.22, 1.06), 0.075, 0.34, glass, 10)
cylinder("Market bowl", (0.16, 0.12, 0.96), 0.16, 0.14, limestone_trim, 14)
save_asset("market_stall")

build_cypress()

new_scene("street_lamp")
cylinder("Base plinth", (0, 0, 0.07), 0.28, 0.14, iron, 8)
cylinder("Base tier", (0, 0, 0.24), 0.21, 0.2, iron, 8)
cylinder("Base collar", (0, 0, 0.4), 0.13, 0.14, iron, 8)
cylinder("Post", (0, 0, 1.82), 0.062, 2.86, iron, 10)
for cz in (0.52, 1.48, 2.74, 3.24):
    cylinder("Post collar", (0, 0, cz), 0.095, 0.065, iron, 10)
bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.075, radius2=0.012, depth=0.18, location=(0, 0, 3.36))
bpy.context.object.data.materials.append(iron)
cube("Lamp arm", (0.24, 0, 3.16), (0.58, 0.075, 0.075), iron, 0.012)
brace_xz("Arm brace", (0.04, 2.78), (0.38, 3.14), 0, 0.048, 0.055, iron)
# Preserve exact lantern glass center (0.48, 0, 2.94) matching OmniLight3D
cube("Lantern glass", (0.48, 0, 2.94), (0.28, 0.28, 0.44), glass, 0.01)
for x in (0.32, 0.64):
    for y in (-0.16, 0.16):
        cube("Lantern frame", (x, y, 2.94), (0.036, 0.036, 0.54), iron, 0)
cube("Lantern foot", (0.48, 0, 2.66), (0.4, 0.4, 0.07), iron, 0.01)
bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.33, radius2=0.06, depth=0.18, location=(0.48, 0, 3.30), rotation=(0, 0, pi / 4))
bpy.context.object.data.materials.append(iron)
cube("Lantern finial", (0.48, 0, 3.43), (0.06, 0.06, 0.12), brass, 0.01)
save_asset("street_lamp")

new_scene("city_fountain")
# Plinth & recessed interior floor below water height (0.47m)
cylinder("Fountain plinth", (0, 0, 0.07), 2.18, 0.14, stone, 32)
cylinder("Fountain floor", (0, 0, 0.22), 1.96, 0.16, stone, 32)
lathe(
    "Basin wall",
    [(1.78, 0.14), (2.10, 0.14), (2.10, 0.22), (2.05, 0.26), (2.05, 0.58), (1.78, 0.58), (1.78, 0.14)],
    stone,
    segments=32,
)
lathe(
    "Basin coping",
    [(1.74, 0.57), (2.13, 0.57), (2.14, 0.64), (2.08, 0.67), (1.78, 0.67), (1.74, 0.63), (1.74, 0.57)],
    limestone_trim,
    segments=32,
)
# 8 carved stone piers with pyramidal caps around the rim (~4.3m outer diameter)
for k in range(8):
    ang = k * (pi / 4.0)
    px, py = 1.98 * cos(ang), 1.98 * sin(ang)
    cube("Rim pier", (px, py, 0.41), (0.34, 0.36, 0.58), stone, 0.02, rotation=(0, 0, ang))
    cube("Pier cap", (px, py, 0.72), (0.42, 0.44, 0.08), limestone_trim, 0.015, rotation=(0, 0, ang))
    bpy.ops.mesh.primitive_cone_add(
        vertices=4,
        radius1=0.22,
        radius2=0.04,
        depth=0.14,
        location=(px, py, 0.83),
        rotation=(0, 0, ang + pi / 4.0),
    )
    bpy.context.object.data.materials.append(limestone_trim)
# Central pedestal & two carved bowls (top spout right at 2.04m under spray at 2.05m)
cylinder("Pedestal plinth", (0, 0, 0.38), 0.58, 0.2, stone, 8)
cylinder("Pedestal base", (0, 0, 0.53), 0.44, 0.1, limestone_trim, 16)
cylinder("Pedestal shaft", (0, 0, 0.83), 0.33, 0.5, stone, 12)
for k in range(4):
    ang = k * (pi / 2.0)
    cube("Pedestal rib", (0.31 * cos(ang), 0.31 * sin(ang), 0.83), (0.12, 0.12, 0.46), limestone_trim, 0.015, rotation=(0, 0, ang))
bpy.ops.mesh.primitive_torus_add(major_radius=0.35, minor_radius=0.055, major_segments=20, minor_segments=8, location=(0, 0, 1.09))
bpy.context.object.data.materials.append(limestone_trim)
lathe(
    "Lower bowl",
    [
        (0.0, 1.08), (0.38, 1.08), (0.62, 1.15), (0.86, 1.24), (0.94, 1.32),
        (0.90, 1.36), (0.82, 1.35), (0.76, 1.26), (0.28, 1.22), (0.0, 1.22),
    ],
    limestone_trim,
    segments=28,
)
cylinder("Upper base", (0, 0, 1.3), 0.26, 0.14, stone, 12)
lathe(
    "Upper shaft",
    [(0.0, 1.36), (0.2, 1.36), (0.16, 1.56), (0.15, 1.82), (0.22, 1.86), (0.0, 1.86)],
    stone,
    segments=16,
)
lathe(
    "Upper bowl",
    [
        (0.0, 1.82), (0.2, 1.82), (0.38, 1.9), (0.49, 1.99),
        (0.46, 2.02), (0.39, 2.01), (0.34, 1.94), (0.12, 1.92), (0.0, 1.92),
    ],
    limestone_trim,
    segments=24,
)
cylinder("Spout nozzle", (0, 0, 1.98), 0.08, 0.12, brass, 12)
save_asset("city_fountain")

new_scene("cathedral")
# Nave body & pitched blue-slate roof behind facade gable
cube("Nave", (0, 2.5, 4.8), (13.0, 7.0, 9.6), stone, 0.03)
geometry(
    "Nave gable",
    [(-4.4, -1.0, 9.6), (4.4, -1.0, 9.6), (0, -1.0, 11.45), (-4.4, 6.0, 9.6), (4.4, 6.0, 9.6), (0, 6.0, 11.45)],
    [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (0, 2, 5, 3), (1, 4, 5, 2)],
    stone,
)
nave_slope = atan2(1.85, 4.4)
for side in (-1, 1):
    roof_panel = cube("Nave roof", (side * 2.22, 2.5, 10.55), (4.85, 7.12, 0.16), roof, 0.015)
    roof_panel.rotation_euler.y = side * nave_slope
    for row in range(9):
        y = -0.65 + row * 0.78
        for column in range(7):
            x = side * (0.34 + column * 0.62 + (0.31 if row % 2 else 0.0))
            z = 11.48 - abs(x) * 1.85 / 4.4 + 0.12
            tile = cube("Raised cathedral slate", (x, y, z), (0.58, 0.72, 0.07), roof, 0.022)
            tile.rotation_euler.y = side * nave_slope
    rake = cube("Gable coping", (side * 2.22, -1.06, 10.58), (4.92, 0.24, 0.24), limestone_trim, 0.02)
    rake.rotation_euler.y = side * nave_slope
cube("Nave ridge", (0, 2.5, 11.48), (0.28, 7.2, 0.24), roof, 0.02)
cube("Cross upright", (0, -1.08, 11.98), (0.14, 0.14, 0.95), limestone_trim, 0.015)
cube("Cross bar", (0, -1.08, 12.15), (0.58, 0.14, 0.14), limestone_trim, 0.015)
# Split stepped plinth flanking the ground-level doorway (no clipping across doors or tower plinths)
for sx in (-1, 1):
    cube("Facade plinth", (sx * 2.855, -1.14, 0.34), (2.71, 0.68, 0.68), stone, 0.025)
    cube("Plinth cap", (sx * 2.83, -1.17, 0.72), (2.66, 0.74, 0.11), limestone_trim, 0.02)
cube("Door threshold", (0, -1.25, 0.03), (3.1, 0.72, 0.06), limestone_trim, 0.01)
# Readable stringcourse & upper cornice with corbels across facade
cube("Stringcourse", (0, -1.16, 4.95), (8.7, 0.36, 0.22), limestone_trim, 0.02)
cube("Facade cornice", (0, -1.22, 9.48), (8.7, 0.5, 0.26), limestone_trim, 0.025)
for cx in (-3.6, -2.88, -2.16, -1.44, -0.72, 0.0, 0.72, 1.44, 2.16, 2.88, 3.6):
    cube("Cornice corbel", (cx, -1.14, 9.24), (0.22, 0.3, 0.22), limestone_trim, 0.015)
# Bell towers preserving exact footprint/positions with pilasters, cornices, belfry lancets & banners
for sx in (-1, 1):
    tx = sx * 5.6
    cube("Bell tower", (tx, -0.1, 6.6), (2.5, 3.2, 13.2), stone, 0.03)
    cube("Tower plinth", (tx, -0.1, 0.34), (2.78, 3.46, 0.68), stone, 0.025)
    cube("Tower plinth cap", (tx, -0.1, 0.72), (2.88, 3.56, 0.11), limestone_trim, 0.02)
    for dx in (-1.14, 1.14):
        for dy in (-1.49, 1.49):
            cube("Tower pilaster", (tx + dx, -0.1 + dy, 6.65), (0.34, 0.34, 12.6), stone, 0.02)
    for z in (3.2, 6.4, 9.6, 12.68):
        cube("Tower molding", (tx, -0.1, z), (2.86, 3.56, 0.2), limestone_trim, 0.02)
    for cx in (-0.9, -0.3, 0.3, 0.9):
        cube("Tower corbel", (tx + cx, -1.74, 12.44), (0.2, 0.24, 0.22), limestone_trim, 0.012)
    # Front pointed belfry lancet window
    pointed_panel("Belfry glass", tx, -1.72, -1.62, 11.2, 0.42, 0.72, glass, segs=6)
    cube("Belfry pane", (tx, -1.67, 10.72), (0.84, 0.1, 1.0), glass, 0)
    pointed_arch("Belfry arch", tx, -1.8, -1.62, 11.2, 0.42, 0.72, 0.16, limestone_trim, segs=6)
    for jx in (-0.5, 0.5):
        cube("Belfry jamb", (tx + jx, -1.74, 10.72), (0.16, 0.22, 1.02), limestone_trim, 0.015)
    cube("Belfry mullion", (tx, -1.74, 11.0), (0.07, 0.12, 1.56), limestone_trim, 0)
    cube("Belfry sill", (tx, -1.79, 10.15), (1.22, 0.32, 0.14), limestone_trim, 0.018)
    # Outer side narrow tower belfry opening
    ox = tx + sx * 1.28
    cube("Side belfry glass", (ox, -0.1, 10.95), (0.08, 0.78, 1.5), glass, 0)
    for dy in (-0.47, 0.47):
        cube("Side belfry jamb", (ox + sx * 0.04, -0.1 + dy, 10.95), (0.18, 0.16, 1.56), limestone_trim, 0.015)
    cube("Side belfry head", (ox + sx * 0.05, -0.1, 11.78), (0.2, 1.12, 0.18), limestone_trim, 0.015)
    cube("Side belfry sill", (ox + sx * 0.06, -0.1, 10.12), (0.24, 1.16, 0.14), limestone_trim, 0.015)
    # Muted burgundy heraldic banner with restrained brass cross on tower front
    cube("Banner rod", (tx, -1.8, 7.88), (1.32, 0.09, 0.09), wood, 0.01)
    for rx in (-0.66, 0.66):
        cube("Rod cap", (tx + rx, -1.8, 7.88), (0.11, 0.12, 0.12), brass, 0.01)
    banner_mesh("Tower banner", tx, -1.79, 7.82, 1.06, 3.05, 0.56, red, thickness=0.05)
    cube("Banner cross v", (tx, -1.825, 6.45), (0.11, 0.03, 0.92), brass, 0)
    cube("Banner cross h", (tx, -1.825, 6.62), (0.56, 0.03, 0.11), brass, 0)
    # Four corner pinnacles & slate spire with finial
    for px in (-1.08, 1.08):
        for py in (-1.43, 1.43):
            cube("Pinnacle base", (tx + px, -0.1 + py, 13.06), (0.34, 0.34, 0.56), limestone_trim, 0.015)
            bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.22, radius2=0.02, depth=0.68, location=(tx + px, -0.1 + py, 13.68), rotation=(0, 0, pi / 4))
            bpy.context.object.data.materials.append(limestone_trim)
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=2.12, radius2=0.04, depth=3.45, location=(tx, -0.1, 14.92), rotation=(0, 0, pi / 4))
    bpy.context.object.data.materials.append(roof)
    cylinder("Spire finial", (tx, -0.1, 16.88), 0.045, 0.56, brass, 8)
    cube("Spire crossbar", (tx, -0.1, 16.98), (0.32, 0.06, 0.06), brass, 0.008)
# Stepped Gothic facade buttresses with sloped limestone weatherings
for bx in (-4.1, -2.3, 2.3, 4.1):
    cube("Buttress lower", (bx, -1.28, 2.48), (0.36, 0.62, 4.96), stone, 0.02)
    cube("Buttress cap", (bx, -1.31, 5.02), (0.44, 0.68, 0.16), limestone_trim, 0.02, rotation=(0.28, 0, 0))
    cube("Buttress upper", (bx, -1.2, 6.95), (0.3, 0.46, 3.85), stone, 0.02)
    cube("Buttress top cap", (bx, -1.22, 8.95), (0.38, 0.52, 0.18), limestone_trim, 0.02, rotation=(0.28, 0, 0))
    if abs(bx) < 3.0:
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.2, radius2=0.02, depth=0.68, location=(bx, -1.2, 9.38), rotation=(0, 0, pi / 4))
        bpy.context.object.data.materials.append(limestone_trim)
# Flanking pointed Gothic lancet windows
for wx in (-3.2, 3.2):
    for sill_z, rect_h in ((2.12, 1.2), (5.52, 1.3)):
        spring_z = sill_z + rect_h
        cube("Lancet glass", (wx, -1.06, sill_z + rect_h * 0.5), (0.96, 0.08, rect_h), glass, 0)
        pointed_panel("Lancet head glass", wx, -1.1, -1.0, spring_z, 0.48, 0.85, glass, segs=6)
        pointed_arch("Lancet arch", wx, -1.22, -1.02, spring_z, 0.48, 0.85, 0.16, limestone_trim, segs=6)
        for jx in (-0.56, 0.56):
            cube("Lancet jamb", (wx + jx, -1.14, sill_z + rect_h * 0.5), (0.16, 0.24, rect_h + 0.02), limestone_trim, 0.015)
        cube("Lancet mullion", (wx, -1.12, sill_z + (rect_h + 0.52) * 0.5), (0.065, 0.12, rect_h + 0.52), limestone_trim, 0)
        cube("Lancet transom", (wx, -1.12, sill_z + rect_h * 0.72), (0.96, 0.11, 0.06), limestone_trim, 0)
        cube("Lancet sill", (wx, -1.18, sill_z - 0.06), (1.34, 0.34, 0.14), limestone_trim, 0.018)
# Hero layered Gothic arch portal (retaining ground-level double doors at Z=0)
cube("Main doors", (0, -1.10, 1.62), (2.5, 0.18, 3.24), wood, 0.015)
cube("Door center seam", (0, -1.2, 1.62), (0.1, 0.06, 3.24), wood, 0.01)
for dx in (-0.88, -0.34, 0.34, 0.88):
    for dz in (0.65, 1.55, 2.48):
        cube("Door panel", (dx, -1.2, dz), (0.4, 0.045, 0.68), wood, 0.01)
for dz in (0.65, 1.62, 2.55):
    for side in (-1, 1):
        cube("Door hinge", (side * 0.96, -1.225, dz), (0.5, 0.03, 0.055), iron, 0)
for side in (-1, 1):
    cube("Door handle", (side * 0.22, -1.24, 1.38), (0.09, 0.06, 0.18), brass, 0.01)
cube("Portal transom", (0, -1.26, 3.30), (2.86, 0.42, 0.18), limestone_trim, 0.02)
# 3 concentric stepped archivolts and engaged flanking colonnettes
portal_spring = 3.34
portal_orders = [
    (1.25, 1.62, 0.16, -1.40, -1.00, 1.33, -1.24, 0.09, limestone_trim),
    (1.43, 1.84, 0.17, -1.54, -1.08, 1.515, -1.38, 0.10, stone),
    (1.62, 2.06, 0.19, -1.69, -1.18, 1.715, -1.52, 0.115, limestone_trim),
]
for hw, ah, thick, yf, yb, col_x, col_y, col_r, omat in portal_orders:
    pointed_arch("Portal archivolt", 0, yf, yb, portal_spring, hw, ah, thick, omat, segs=10)
    for side in (-1, 1):
        cube("Colonnette base", (side * col_x, col_y, 0.23), (col_r * 2.5, col_r * 2.5, 0.46), limestone_trim, 0.015)
        cylinder("Colonnette shaft", (side * col_x, col_y, 1.82), col_r, 2.72, omat, 12)
        cube("Colonnette cap", (side * col_x, col_y, 3.26), (col_r * 2.7, col_r * 2.7, 0.16), limestone_trim, 0.018)
# Glazed pointed tympanum fanlight with Gothic tracery inside innermost order
pointed_panel("Portal fanlight", 0, -1.14, -1.02, portal_spring, 1.25, 1.62, glass, segs=10)
for mx in (-0.44, 0.44):
    cube("Fanlight mullion", (mx, -1.18, 3.98), (0.075, 0.12, 1.28), limestone_trim, 0.01)
bpy.ops.mesh.primitive_torus_add(
    major_radius=0.36, minor_radius=0.045, major_segments=20, minor_segments=8,
    location=(0, -1.19, 4.18), rotation=(pi / 2, 0, 0),
)
bpy.context.object.data.materials.append(limestone_trim)
brace_xz("Fanlight tracery", (-0.44, 4.32), (0.0, 4.84), -1.18, 0.065, 0.1, limestone_trim)
brace_xz("Fanlight tracery", (0.44, 4.32), (0.0, 4.84), -1.18, 0.065, 0.1, limestone_trim)
# Central Gothic rose window with radial tracery cleanly above portal apex
rose_z = 7.45
cylinder("Rose glass", (0, -1.08, rose_z), 1.08, 0.1, glass, 24, rotation=(pi / 2, 0, 0))
bpy.ops.mesh.primitive_torus_add(
    major_radius=1.16, minor_radius=0.14, major_segments=32, minor_segments=10,
    location=(0, -1.18, rose_z), rotation=(pi / 2, 0, 0),
)
bpy.context.object.data.materials.append(limestone_trim)
bpy.ops.mesh.primitive_torus_add(
    major_radius=0.30, minor_radius=0.05, major_segments=20, minor_segments=8,
    location=(0, -1.18, rose_z), rotation=(pi / 2, 0, 0),
)
bpy.context.object.data.materials.append(limestone_trim)
for k in range(4):
    ang = k * (pi / 4.0)
    cube("Rose spoke", (0, -1.17, rose_z), (2.22, 0.1, 0.065), limestone_trim, 0, rotation=(0, ang, 0))
save_asset("cathedral")

build_broadleaf_tree()

build_coconut_palm()
build_stone_planter()

bpy.data.scenes.remove(bpy.data.scenes.get("Scene"))
bpy.context.window.scene = bpy.data.scenes.get("townhouse")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "art_source" / "city.blend"))
