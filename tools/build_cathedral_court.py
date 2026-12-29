"""Build the approved cathedral terrace and its collision-layout metadata. Run with Blender --background --python."""
import ast
import json
import random
from math import ceil, cos, hypot, pi, sin, sqrt
from pathlib import Path

import bmesh
import bpy

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art_source"
# Reuse the project's mesh primitives without executing its runtime export jobs.
names = {'surface', 'cube', 'cylinder', 'geometry', 'lathe'}
source = ast.parse((ROOT / 'tools/build_city.py').read_text())
helpers = ast.Module(body=[n for n in source.body if isinstance(n, ast.FunctionDef) and n.name in names], type_ignores=[])
exec(compile(helpers, str(ROOT / 'tools/build_city.py'), 'exec'))
bpy.ops.wm.read_factory_settings(use_empty=True)
stone = surface('CourtStone', (0.57, 0.56, 0.52), roughness=0.86)
trim = surface('CourtTrim', (0.73, 0.71, 0.65), roughness=0.81)
paving = surface('CourtPaving', (0.69, 0.68, 0.62), roughness=0.9)
rock = surface('CourtRock', (0.29, 0.27, 0.25), roughness=0.97)
moss = surface('CourtMoss', (0.19, 0.25, 0.12), roughness=0.98)


def prism(name, outline, low, high, mat):
    n = len(outline)
    vertices = [(x, y, low) for x, y in outline] + [(x, y, high) for x, y in outline]
    faces = [tuple(reversed(range(n))), tuple(range(n, n * 2))]
    faces += [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    return geometry(name, vertices, faces, mat)


def path_band(name, points, width, height, mat):
    vertices, faces = [], []
    for i, (x, y, z) in enumerate(points):
        before, after = points[max(0, i - 1)], points[min(len(points) - 1, i + 1)]
        dx, dy = after[0] - before[0], after[1] - before[1]
        length = hypot(dx, dy)
        nx, ny = -dy / length * width / 2, dx / length * width / 2
        vertices += [(x + nx, y + ny, z - height / 2), (x - nx, y - ny, z - height / 2),
                     (x - nx, y - ny, z + height / 2), (x + nx, y + ny, z + height / 2)]
        if i:
            a, b = (i - 1) * 4, i * 4
            faces += [(a + j, a + (j + 1) % 4, b + (j + 1) % 4, b + j) for j in range(4)]
    faces += [(3, 2, 1, 0), tuple(range(len(vertices) - 4, len(vertices)))]
    return geometry(name, vertices, faces, mat)


# XY are the Blender floor plane; the front points toward negative Blender Y.
arc = [(11 * cos(i * pi / 80), -7.7 * sin(i * pi / 80)) for i in range(81)]
outline = arc + [(-11, 7.7), (11, 7.7)]
prism('CourtDeck', outline, -0.50, 0, paving)
closed = outline + [outline[0]]
for z, width, h in [(-0.08, 0.38, 0.16), (-0.40, 0.56, 0.14), (-0.66, 0.72, 0.16)]:
    path_band('CourtTrimCornice', [(x, y, z) for x, y in closed], width, h, trim)
prism('CourtStoneUnderDeck', [(x * 0.985, y * 0.985) for x, y in outline], -0.64, -0.48, stone)

# Turned stone balusters with a shared source mesh, then batch for GLB export.
profile = [(0, 0), (.115, 0), (.115, .08), (.078, .11), (.055, .23), (.093, .38),
           (.098, .45), (.065, .55), (.055, .68), (.095, .72), (.095, .78), (0, .78)]
prototype = lathe('CourtRailBaluster', profile, trim, segments=10, smooth=True)
prototype.hide_render = True


def railing(points):
    for z, w, h in [(0.105, .29, .17), (0.96, .33, .13), (1.055, .40, .08)]:
        path_band('CourtRailCoping', [(x, y, base + z) for x, y, base in points], w, h, trim)
    rail_paths.append([[x, base, -y] for x, y, base in points])
    for i, (x, y, base) in enumerate(points):
        obj = bpy.data.objects.new('CourtRailBaluster', prototype.data)
        bpy.context.scene.collection.objects.link(obj)
        obj.location = (x, y, base + .18)
        if i % 8 == 0 or i == len(points)-1:
            cube('CourtRailPier', (x, y, base + .57), (.38, .38, 1.14), stone, .02)
            cube('CourtRailPierCap', (x, y, base + 1.16), (.51, .51, .15), trim, .025)
            cube('CourtRailPierFoot', (x, y, base + .12), (.48, .48, .24), trim, .02)


rail_paths = []

# The central front has an uninterrupted balustrade; openings are near the side stairs.
railing([(10.78 * cos(t), -7.50 * sin(t), 0) for t in [0.69 + i * (pi - 1.38) / 92 for i in range(93)]])
for sign in [-1, 1]:
    railing([(sign * 10.78, 7.5 - i * 7.1 / 24, 0) for i in range(25)])
    railing([(sign * 10.78 * cos(t), -7.5 * sin(t), 0) for t in [i * .21 / 8 for i in range(9)]])

# Piers and true open arches occupy a front structural arcade beneath the curved deck.
pier_x = [-9.2, -4.6, 0, 4.6, 9.2]
for row_y in [-4.75, 4.7]:
    for i, x in enumerate(pier_x):
        bottom = -13.0 + (i % 2) * .7
        cube('CourtPierShaft', (x, row_y, (bottom - .65) / 2), (1.38, 1.75, -.65 - bottom), stone, .045)
        for z, size, h in [(-.91, 2.12, .42), (-1.32, 1.77, .28), (bottom+.25, 1.9, .5), (bottom+.65, 1.65, .25)]:
            cube('CourtPierCapital', (x, row_y, z), (size, size, h), trim, .035)
        for z in [-3.0, -6.4, -9.8]:
            cube('CourtPierCourse', (x, row_y, z), (1.47, 1.84, .12), trim, .008)
for i in range(4):
    center = (pier_x[i] + pier_x[i+1]) / 2
    inner, outer, spring = 1.61, 2.05, -4.2
    for j in range(15):
        a0, a1 = j*pi/15+.012, (j+1)*pi/15-.012
        # Extruded arch voussoir, hollow below the inner arc.
        cross = [(center+inner*cos(a0), spring+inner*sin(a0)),
                 (center+outer*cos(a0), spring+outer*sin(a0)),
                 (center+outer*cos(a1), spring+outer*sin(a1)),
                 (center+inner*cos(a1), spring+inner*sin(a1))]
        vertices = [(x,y,z) for y in [-5.56,-4.28] for x,z in cross]
        faces = [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
        geometry('CourtArchVoussoir', vertices, faces, trim)
    # Spandrel above the arch curve, leaving its full opening clear.
    for j in range(18):
        x0, x1 = center-outer + j*outer*2/18, center-outer+(j+1)*outer*2/18
        z0 = spring + sqrt(max(0,outer*outer-(x0-center)**2))
        z1 = spring + sqrt(max(0,outer*outer-(x1-center)**2))
        vertices = [(x,y,z) for y in [-5.4,-4.45] for x,z in [(x0,z0),(x1,z1),(x1,-.63),(x0,-.63)]]
        geometry('CourtArchSpandrel',vertices,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],stone)

stairs = []
for sign in [-1, 1]:
    x, start, run, count = sign * 10.1, -2.55, 5.6, 10
    cube('CourtStairsLanding',(x,-2.45,-.15),(2.8,1.7,.3),paving,.025)
    for step in range(count):
        y = start-(step+.5)*run/count
        high = -(step+1)*1.08/count
        cube('CourtStairsTread',(x,y,high-.09),(2.65,run/count+.035,.18),paving,.014)
        for side in [-1,1]:
            cube('CourtStairsCheek',(x+side*1.48,y,high-.20),(.31,run/count+.02,.54),stone,.015)
    for side in [-1,1]:
        railing([(x+side*1.48,start-i*run/18,-i*1.08/18) for i in range(19)])
    cube('CourtStairsLowerLanding',(x,start-run-.55,-1.2),(3.3,1.7,.24),paving,.025)
    cube('CourtPierLanding',(x,start-run-.55,-7.2),(1.05,1.3,12.0),stone,.035)
    stairs.append({'godot_top':[x,0,-start],'godot_bottom':[x,-1.08,-start+run],'width':2.65})
bpy.data.objects.remove(prototype,do_unlink=True)

# Stratified irregular rock columns, with broad facets rather than texture-sized noise.
rng = random.Random(2815)
for side in [-1,1]:
    for i in range(11):
        cx = side * (13.3 + (i%3)*2.4) if i < 7 else side * (1.0 + (i-7)*5.4)
        cy = -6.8 + i*2.8 if i < 7 else 10.8
        radius = rng.uniform(2.1,3.6)
        top = rng.uniform(-1.0,3.6) if i < 7 else rng.uniform(-2.5,-1.0)
        angles = [j*2*pi/9+rng.uniform(-.09,.09) for j in range(9)]
        outline_rock = [(cos(a)*radius*rng.uniform(.83,1.12),sin(a)*radius*rng.uniform(.75,1.13)) for a in angles]
        vertices = []
        levels = [-15.6,-12.2,-9.8,-7.0,-4.7,-2.9,top]
        for k, z in enumerate(levels):
            scale = [1.16,.91,1.08,.90,1.03,.82,.91][k]
            vertices += [(cx+x*scale+rng.uniform(-.33,.33),cy+y*scale+rng.uniform(-.23,.23),z+rng.uniform(-.25,.25)) for x,y in outline_rock]
        faces = [tuple(reversed(range(9))),tuple(range(54,63))]
        faces += [(k*9+j,k*9+(j+1)%9,(k+1)*9+(j+1)%9,(k+1)*9+j) for k in range(6) for j in range(9)]
        cliff = geometry('CourtRockCliff',vertices,faces,rock)
        bevel = cliff.modifiers.new('Weathered ledges', 'BEVEL')
        bevel.width = .09
        bevel.segments = 1
        cap = [(x,y,z+.045) for x,y,z in vertices[-9:]]
        geometry('CourtMossLedge',cap,[tuple(range(9))],moss)
        if i%2==0:
            prism('CourtRockLedge',[(cx+x*1.1,cy+y*1.1) for x,y in outline_rock],-6.6,-6.15,rock)

# A cleft at the right edge gives the waterfall a real source and backing wall.
prism('CourtRockWaterfallSource',[(12.5,-8.7),(16.5,-8.9),(16.0,-12.5),(12.4,-12.5)],-14.8,.02,rock)
for x in [12.2,16.4]:
    cube('CourtRockWaterfallBank',(x,-10.6,.18),(.7,4.5,.65),rock,.15)

# Large broken fragments at the feet and on ledges break the repeating column rhythm.
for side in [-1,1]:
    for i in range(12):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,
            location=(side*rng.uniform(11.7,20),rng.uniform(-8,11),rng.uniform(-12,-3)))
        obj=bpy.context.object
        obj.name='CourtRockFragment'
        obj.scale=(rng.uniform(.7,1.8),rng.uniform(.8,1.6),rng.uniform(.5,1.5))
        obj.data.materials.append(rock)

# Planar UVs, corrected outward normals, then batch by semantic material.
for obj in list(bpy.context.scene.objects):
    if obj.type != 'MESH':continue
    if obj.modifiers:
        bpy.context.view_layer.objects.active=obj
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    bm=bmesh.new();bm.from_mesh(obj.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(obj.data);bm.free()
    uv=obj.data.uv_layers.get('UVMap') or obj.data.uv_layers.new(name='UVMap')
    for poly in obj.data.polygons:
        for li in poly.loop_indices:
            co=obj.matrix_world@obj.data.vertices[obj.data.loops[li].vertex_index].co
            uv.data[li].uv=(co.x/4,co.y/4)
for material in [paving,stone,trim,rock,moss]:
    objects=[o for o in bpy.context.scene.objects if o.type=='MESH' and o.data.materials and o.data.materials[0]==material]
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:obj.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join()
    obj=bpy.context.object;obj.name=material.name
    bpy.context.scene.cursor.location=(0,0,0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
metadata={'origin_godot':[0,13.08,-23.3],'deck_y_local':0,'deck_outline':[[x,-y] for x,y in outline],'rail_paths':rail_paths,'court_half_width':11,'front_radius':7.7,'stairs':stairs,
          'vertices':sum(len(o.data.vertices) for o in objects),
          'triangles':sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in objects),
          'mesh_instances':len(objects),'materials':[m.name for m in [paving,stone,trim,rock,moss]]}
(OUT/'cathedral_court_geometry.json').write_text(json.dumps(metadata,indent=2)+'\n')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'cathedral_court.blend'))
bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/city/cathedral_court.glb'),export_format='GLB',use_selection=False,export_yup=True,export_cameras=False,export_lights=False,export_apply=True)
print('COURT_GEOMETRY',json.dumps(metadata))
