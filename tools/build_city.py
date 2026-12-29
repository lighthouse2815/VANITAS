"""Build the city's reusable Blender models.

blender --background --factory-startup --python-exit-code 1 --python tools/build_city.py
"""

from math import acos, atan2, cos, hypot, pi, sin
from pathlib import Path

import bpy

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

new_scene("cypress")
# Carved low stone curb matching existing planter footprint
cylinder("Planter base", (0, 0, 0.06), 0.68, 0.12, stone, 16)
cylinder("Planter", (0, 0, 0.28), 0.64, 0.36, stone, 16)
lathe(
    "Planter rim",
    [(0.54, 0.44), (0.69, 0.44), (0.69, 0.52), (0.54, 0.52), (0.54, 0.44)],
    limestone_trim,
    segments=16,
)
cylinder("Planter soil", (0, 0, 0.44), 0.56, 0.08, soil, 14)
branch_between("Trunk", (0, 0, 0.42), (0, 0, 1.85), 0.16, 0.09, wood, segments=10)
# Organic clustered flame-shaped cypress crown (~1.8m wide, ~4.8m tall)
cypress_clusters = [
    # Lower shaded moss skirt
    ((0.36, 0.12, 1.48), (0.52, 0.48, 0.66), leaves_dark, 0.4),
    ((-0.34, 0.22, 1.54), (0.50, 0.52, 0.68), leaves_dark, 1.7),
    ((-0.08, -0.36, 1.46), (0.52, 0.46, 0.64), leaves_dark, 2.9),
    ((0.12, -0.1, 1.78), (0.58, 0.56, 0.72), leaves_dark, 4.1),
    # Mid lush olive-moss body
    ((0.28, -0.24, 2.18), (0.48, 0.46, 0.72), leaves, 0.9),
    ((-0.3, -0.05, 2.3), (0.46, 0.48, 0.74), leaves, 2.1),
    ((0.02, 0.3, 2.26), (0.48, 0.44, 0.72), leaves, 3.3),
    ((-0.12, -0.16, 2.86), (0.46, 0.44, 0.74), leaves, 4.8),
    ((0.22, 0.12, 2.98), (0.42, 0.40, 0.70), leaves_light, 5.5),
    # Upper tapering flame tufts
    ((-0.14, 0.16, 3.48), (0.36, 0.36, 0.64), leaves, 1.2),
    ((0.1, -0.12, 3.62), (0.34, 0.32, 0.62), leaves_light, 2.6),
    ((0.0, 0.02, 4.08), (0.28, 0.28, 0.58), leaves, 3.8),
    ((0.02, -0.03, 4.34), (0.19, 0.19, 0.42), leaves_light, 4.6),
]
for idx, (loc, scale, mat, phase) in enumerate(cypress_clusters):
    foliage_puff(f"Cypress foliage {idx}", loc, scale, mat, phase=phase, subdivisions=2, jitter=0.17, taper=0.22)
    cx, cy, cz = loc
    sx, sy, sz = scale
    for sprig in range(12):
        angle = sprig * 2.399 + phase
        horizontal = 0.55 + (sprig % 3) * 0.12
        start = (cx + cos(angle) * sx * 0.7, cy + sin(angle) * sy * 0.7, cz + (sprig % 3 - 1) * sz * 0.22)
        direction = (cos(angle) * horizontal, sin(angle) * horizontal, 0.48 + (sprig % 4) * 0.12)
        leaf_blade(f"Cypress pointed leaf {idx}-{sprig}", start, direction, 0.38 + (sprig % 2) * 0.06, 0.13, mat, droop=0.04)
save_asset("cypress")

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

new_scene("broadleaf_tree")
# Grounded organic flared trunk (~6m total crown height, ~4m crown width)
lathe(
    "Tree trunk",
    [
        (0.0, 0.0), (0.44, 0.0), (0.33, 0.36), (0.25, 0.85),
        (0.22, 1.55), (0.19, 2.25), (0.15, 2.85), (0.0, 2.85),
    ],
    wood,
    segments=12,
    smooth=True,
)
for k in range(4):
    ang = k * (pi / 2.0) + 0.35
    branch_between(
        f"Root flare {k}",
        (0.2 * cos(ang), 0.2 * sin(ang), 0.42),
        (0.46 * cos(ang), 0.46 * sin(ang), 0.0),
        0.13,
        0.09,
        wood,
        segments=7,
    )
# 4 primary spreading boughs visible beneath the foliage cloud
boughs = [
    ((0.0, 0.0, 2.05), (1.05, 0.35, 3.35), 0.14, 0.075),
    ((0.0, 0.0, 2.15), (-0.98, 0.52, 3.45), 0.14, 0.075),
    ((0.0, 0.0, 2.2), (-0.42, -1.02, 3.35), 0.13, 0.07),
    ((0.0, 0.0, 2.25), (0.58, -0.88, 3.5), 0.13, 0.07),
]
for idx, (p0, p1, r1, r2) in enumerate(boughs):
    branch_between(f"Bough {idx}", p0, p1, r1, r2, wood, segments=8)
# Painterly 3-tier organic foliage cloud (~4.0m wide, ~6.0m tall)
broadleaf_clusters = [
    # Lower shaded moss underside
    ((1.12, 0.22, 3.32), (0.86, 0.82, 0.68), leaves_dark, 0.4),
    ((-1.08, 0.48, 3.38), (0.88, 0.84, 0.70), leaves_dark, 1.5),
    ((-0.44, -1.06, 3.28), (0.84, 0.82, 0.66), leaves_dark, 2.6),
    ((0.68, -0.94, 3.36), (0.82, 0.78, 0.66), leaves_dark, 3.8),
    ((0.08, 1.02, 3.42), (0.86, 0.80, 0.68), leaves_dark, 4.9),
    ((0.0, -0.04, 3.52), (0.94, 0.90, 0.72), leaves_dark, 5.7),
    # Mid lush moss-olive body
    ((1.06, -0.32, 4.02), (0.86, 0.82, 0.74), leaves, 0.8),
    ((-1.02, -0.24, 4.10), (0.86, 0.84, 0.76), leaves, 1.9),
    ((0.72, 0.86, 4.14), (0.82, 0.80, 0.72), leaves, 3.0),
    ((-0.68, 0.88, 4.18), (0.84, 0.80, 0.74), leaves, 4.2),
    ((0.05, -0.92, 4.08), (0.82, 0.78, 0.72), leaves, 5.3),
    ((0.0, 0.08, 4.35), (0.98, 0.92, 0.82), leaves, 2.2),
    # Sunlit olive crown dome (~6.0m peak)
    ((0.58, 0.24, 4.92), (0.76, 0.72, 0.68), leaves_light, 0.6),
    ((-0.62, 0.14, 4.96), (0.74, 0.72, 0.68), leaves_light, 1.8),
    ((-0.14, -0.58, 4.86), (0.72, 0.68, 0.64), leaves_light, 3.1),
    ((0.18, 0.54, 5.02), (0.72, 0.68, 0.64), leaves_light, 4.4),
    ((0.0, -0.02, 5.32), (0.74, 0.70, 0.62), leaves_light, 5.2),
]
for idx, (loc, scale, mat, phase) in enumerate(broadleaf_clusters):
    foliage_puff(f"Crown puff {idx}", loc, scale, mat, phase=phase, subdivisions=2, jitter=0.16, taper=0.05)
for cluster, (cx, cy, cz, radius, mat) in enumerate([
    (-0.95, -0.72, 3.55, 0.38, leaves_dark),
    (0.78, -0.92, 3.72, 0.40, leaves),
    (-0.62, -0.88, 4.2, 0.36, leaves),
    (0.62, -0.78, 4.45, 0.36, leaves_light),
    (0.0, -0.76, 4.82, 0.30, leaves_light),
]):
    for leaf_index in range(11):
        angle = leaf_index * 2.399 + cluster * 0.63
        radial = radius * (0.42 + 0.5 * ((leaf_index % 4) / 3.0))
        start = (cx + cos(angle) * radial, cy + sin(angle) * radial * 0.42, cz + (leaf_index % 3 - 1) * 0.1)
        direction = (cos(angle) * 0.75, sin(angle) * 0.45, (leaf_index % 3 - 0.35) * 0.42)
        leaf_blade(f"Broadleaf leaf {cluster}-{leaf_index}", start, direction, 0.34 + (leaf_index % 3) * 0.06, 0.095, mat, droop=0.08)
save_asset("broadleaf_tree")

new_scene("coconut_palm")
cylinder("Palm root base", (0, 0, 0.08), 0.34, 0.16, soil, 12)
for ring, z in enumerate([0.55, 1.05, 1.55, 2.05, 2.55, 3.05, 3.55]):
    cylinder(f"Trunk growth ring {ring}", (0, 0, z), 0.19 - ring * 0.012, 0.075, limestone_trim, 12)
branch_between("Curved palm trunk lower", (0, 0, 0.12), (0.06, 0.0, 2.7), 0.24, 0.17, wood, segments=12)
branch_between("Curved palm trunk crown", (0.06, 0, 2.7), (0.43, 0.02, 4.15), 0.17, 0.115, wood, segments=12)
for frond in range(11):
    angle = frond * 2.0 * pi / 11.0
    horizontal = 1.0 + 0.16 * (frond % 3)
    direction = (cos(angle) * horizontal, sin(angle) * horizontal, 0.2 + 0.16 * (frond % 4))
    start = (0.43, 0.02, 4.12 + 0.035 * (frond % 2))
    length = 2.05 + 0.18 * (frond % 3)
    branch_between(f"Palm frond rib {frond}", start, (start[0] + direction[0] * length, start[1] + direction[1] * length, start[2] + direction[2] * length * 0.52), 0.055, 0.018, leaves_light if frond % 3 == 0 else leaves, segments=7)
    dx, dy = direction[0], direction[1]
    magnitude = hypot(dx, dy)
    dx, dy = dx / magnitude, dy / magnitude
    side = (-dy, dx)
    for leaflet in range(13):
        t = 0.22 + leaflet * 0.057
        center = (start[0] + dx * length * t, start[1] + dy * length * t, start[2] + direction[2] * length * t * 0.52)
        fan = (0.35 + 0.38 * sin(pi * t)) * (1 if leaflet % 2 == 0 else -1)
        for edge in (-1, 1):
            leaf_direction = (dx * 0.32 + side[0] * fan * edge, dy * 0.32 + side[1] * fan * edge, -0.52 - 0.25 * abs(edge))
            leaf_blade(f"Palm leaflet {frond}-{leaflet}-{edge}", center, leaf_direction, 0.52, 0.09, leaves_light if (frond + leaflet) % 5 == 0 else leaves, droop=0.22)
for nut in range(3):
    angle = nut * 2.0 * pi / 3.0
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.16, location=(0.4 + cos(angle) * 0.2, sin(angle) * 0.2, 4.02))
    bpy.context.object.name = "Coconut"
    bpy.context.object.scale = (1.0, 0.86, 1.15)
    bpy.context.object.data.materials.append(wood)
save_asset("coconut_palm")

new_scene("stone_planter")
# Carved ~1.5m square, 0.5m tall warm limestone planter
cube("Planter plinth", (0, 0, 0.05), (1.50, 1.50, 0.10), stone, 0.018)
cube("Planter body", (0, 0, 0.26), (1.40, 1.40, 0.32), stone, 0.02)
for sx in (-1, 1):
    for sy in (-1, 1):
        cube("Corner pilaster", (sx * 0.64, sy * 0.64, 0.27), (0.18, 0.18, 0.34), stone, 0.015)
for sy in (-1, 1):
    cube("Rim front back", (0, sy * 0.66, 0.46), (1.50, 0.18, 0.08), limestone_trim, 0.015)
for sx in (-1, 1):
    cube("Rim left right", (sx * 0.66, 0, 0.46), (0.18, 1.14, 0.08), limestone_trim, 0.015)
cube("Planter soil", (0, 0, 0.41), (1.18, 1.18, 0.06), soil, 0)
# Low organic moss-olive shrub with restrained cream and muted blush blossoms
planter_foliage = [
    ((0.0, 0.0, 0.66), (0.48, 0.46, 0.28), leaves_dark, 0.5),
    ((-0.34, -0.26, 0.60), (0.34, 0.32, 0.22), leaves, 1.6),
    ((0.36, -0.24, 0.61), (0.34, 0.30, 0.22), leaves, 2.7),
    ((-0.32, 0.30, 0.62), (0.32, 0.32, 0.22), leaves_dark, 3.8),
    ((0.32, 0.28, 0.62), (0.32, 0.30, 0.22), leaves, 4.9),
    ((0.02, -0.14, 0.78), (0.36, 0.34, 0.22), leaves_light, 1.1),
    ((-0.08, 0.16, 0.75), (0.32, 0.30, 0.20), leaves_light, 3.3),
]
for idx, (loc, scale, mat, phase) in enumerate(planter_foliage):
    foliage_puff(f"Shrub puff {idx}", loc, scale, mat, phase=phase, subdivisions=2, jitter=0.14)
blossoms = [
    ((-0.32, -0.44, 0.74), flower_cream, 0.06),
    ((-0.12, -0.36, 0.88), flower_cream, 0.058),
    ((0.22, -0.38, 0.76), flower_cream, 0.056),
    ((0.40, -0.16, 0.78), flower_rose, 0.055),
    ((-0.04, 0.04, 0.96), flower_cream, 0.06),
    ((0.22, 0.22, 0.84), flower_cream, 0.052),
    ((-0.28, 0.18, 0.82), flower_rose, 0.054),
    ((0.04, 0.38, 0.78), flower_rose, 0.052),
    ((-0.44, -0.06, 0.74), flower_cream, 0.052),
]
for idx, (loc, mat, rad) in enumerate(blossoms):
    foliage_puff(f"Blossom {idx}", loc, (rad, rad, rad * 0.85), mat, phase=idx * 1.1, subdivisions=1, jitter=0.07)
save_asset("stone_planter")

bpy.data.scenes.remove(bpy.data.scenes.get("Scene"))
bpy.context.window.scene = bpy.data.scenes.get("townhouse")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "art_source" / "city.blend"))
