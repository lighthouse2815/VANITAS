"""Build the natural town landscape with Blender. Godot world units in metres."""
import json
import random
from math import cos, exp, hypot, pi, sin
from pathlib import Path
import bpy
from mathutils import Vector, noise
from mathutils.geometry import interpolate_bezier

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT/'art_source/city_style/natural_map'
PLAN = json.loads((OUT/'layout.json').read_text())
R = random.Random(2815)
bpy.ops.wm.read_factory_settings(use_empty=True)


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x-a)/(b-a)))
    return t*t*(3-2*t)


def closest(x, z, path):
    best, water = 1e6, 0.0
    for a,b in zip(path,path[1:]):
        dx,dz=b[0]-a[0],b[1]-a[1]
        t=max(0,min(1,((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz)))
        d=hypot(x-a[0]-t*dx,z-a[1]-t*dz)
        if d<best:
            best=d
            water=a[2]+t*(b[2]-a[2]) if len(a)>2 else 0.0
    return best,water


UPPER = [(23,-49,24),(21,-40,18),(18,-31,13.5),(16,-22,13.15),(14.2,-13,13.10)]
LOWER = [(14.2,-9,-.15),(22,-7,-.35),(31,-5,-.55),(39,2,-.8),(42,14,-.8),(53,26,-1.2),(61,40,-1.8),(81,59,-2.4)]
CANAL = [(-70,17,-.8),(-46,14,-.8),(42,14,-.8)]
def curved(path, steps=5):
    points=[Vector(p) for p in path]
    result=[]
    for i in range(len(points)-1):
        a,b=points[i:i+2]
        before=points[max(0,i-1)];after=points[min(len(points)-1,i+2)]
        result += [tuple(v) for v in interpolate_bezier(a,a+(b-before)/6,b-(after-a)/6,b,steps+1)][:-1]
    return result+[tuple(points[-1])]

STREAMS = [(curved(UPPER),1.45),(curved(LOWER),2.1),(curved(CANAL),2.5)]
TRAILS = [curved(p) for p in PLAN['trails']]


def base_height(x,z):
    broad=noise.fractal(Vector((x*.018,z*.018,2.7)),.9,2,3)
    detail=noise.noise(Vector((x*.095,z*.095,6.1)))
    urban=(1-smooth(30,40,abs(x)))*(1-smooth(36,45,z))*smooth(-22,-14,z)
    h=(2.4+2.7*broad+.15*detail)*(1-urban)
    north=smooth(21,66,-z)
    mountains=(22*exp(-((x+38)/28)**2-((z+64)/25)**2)
               +37*exp(-((x-24)/30)**2-((z+86)/31)**2)
               +24*exp(-((x-65)/25)**2-((z+56)/26)**2))
    h+=north*(9+12*max(0,broad))+mountains
    side=smooth(10.5,15.5,abs(x))*(1-smooth(28,39,abs(x)))
    shelf=13.0*smooth(15,20.5,-z)*side*(1-smooth(32,40,-z))
    h=max(h,shelf)
    back=(1-smooth(19,30,abs(x)))*smooth(26,30,-z)*(1-smooth(34,45,-z))
    h=h*(1-back)+13.02*back
    # Keep the open space below the terrace and the existing town pads.
    gorge=(1-smooth(10.5,13,abs(x)))*smooth(14,17,-z)*(1-smooth(30,34,-z))
    h*=1-gorge
    coast=hypot(x/108,(z-1)/104)+.035*sin(x*.049+z*.037)
    h=h*(1-smooth(.72,.98,coast))-8*smooth(.74,1.08,coast)
    return h


def height(x,z):
    h=base_height(x,z)
    for path,w in STREAMS:
        d,level=closest(x,z,path)
        bank=1-smooth(w+.7,w+4,d)
        h=h*(1-bank)+(level+.85)*bank
    # Cut every bed after shaping banks, so a tributary cannot dam its neighbour.
    for path,w in STREAMS:
        d,level=closest(x,z,path)
        cut=1-smooth(w-.25,w+.4,d)
        h=min(h,h*(1-cut)+(level-.65)*cut)
    # Preserve the footings of the existing two canal bridges and approach avenues.
    for cx in (0,-23):
        d=abs(x-cx)
        if 10.8<z<17.2 and 3.3<d<5.3:
            h=max(h,0.0)
    return h


def material(name,color):
    m=bpy.data.materials.new(name);m.diffuse_color=(*color,1)
    m.use_nodes=True
    m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(*color,1)
    m.node_tree.nodes.get('Principled BSDF').inputs['Roughness'].default_value=.94
    return m


def mesh(name,vertices,faces,mat,smooth_shading=False):
    data=bpy.data.meshes.new(name);data.from_pydata(vertices,[],faces);data.update()
    obj=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    if smooth_shading:
        for p in data.polygons:p.use_smooth=True
    return obj


GROUND=material('LandscapeGround',(.29,.37,.20))
WATER=material('LandscapeWater',(.12,.28,.31))
FALL=material('LandscapeFall',(.65,.76,.75))
ROCK=material('LandscapeRock',(.38,.41,.42))
vertices=[];faces=[];walk=[]
count,step=481,.625
samples=[]
for j in range(count):
    z=-150+j*step
    row=[]
    for i in range(count):
        x=-150+i*step;h=height(x,z)
        vertices.append((x,-z,h));row.append(round(h,4))
    samples.append(row)
for j in range(count-1):
    z=-150+(j+.5)*step
    for i in range(count-1):
        x=-150+(i+.5)*step;a=j*count+i
        triangles=[(a,a+count+1,a+1),(a,a+count,a+count+1)]
        faces+=triangles
        wet=any(closest(x,z,p)[0]<w-.2 for p,w in STREAMS)
        if not wet and height(x,z)>-2.5:walk+=triangles
surface=mesh('LandscapeSurface',vertices,faces,GROUND,True)
colors=surface.data.color_attributes.new(name='PathMask',type='FLOAT_COLOR',domain='POINT')
for i,v in enumerate(vertices):
    distance=min(closest(v[0],-v[1],p)[0] for p in TRAILS)
    colors.data[i].color=(1-smooth(.7,1.9,distance),0,0,1)
surface.data.color_attributes.active_color=colors
color_node=GROUND.node_tree.nodes.new('ShaderNodeVertexColor')
color_node.layer_name='PathMask'
GROUND.node_tree.links.new(color_node.outputs['Color'],GROUND.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
nav=mesh('LandscapeCollision',vertices,walk,GROUND)
nav.hide_render=True

# Ribbons follow the bank grades; actual flowing water, not blue painted ground.
for index,(path,width) in enumerate(STREAMS):
    v=[];f=[];uv=[];length=0.0
    for a,b in zip(path,path[1:]):
        dx,dz=b[0]-a[0],b[1]-a[1];dist=hypot(dx,dz);steps=max(2,int(dist/.8))
        for k in range(steps):
            t=k/steps;x=a[0]+t*dx;z=a[1]+t*dz;y=a[2]+t*(b[2]-a[2])
            nx,nz=-dz/dist,dx/dist
            for edge in (-1,1):
                w=width*(1+.055*sin(length*.7))
                v.append((x+nx*w*edge,-z-nz*w*edge,y));uv.append(((edge+1)/2,length/8))
            length+=dist/steps
    x,z,y=path[-1];nx,nz=-dz/dist,dx/dist
    v += [(x-nx*width,-z+nz*width,y),(x+nx*width,-z-nz*width,y)]
    uv += [(0,length/8),(1,length/8)]
    for k in range(len(v)//2-1):f.append((k*2,k*2+1,k*2+3,k*2+2))
    obj=mesh('LandscapeWater'+str(index),v,f,WATER)
    layer=obj.data.uv_layers.new(name='UVMap')
    for poly in obj.data.polygons:
        for li in poly.loop_indices:layer.data[li].uv=uv[obj.data.loops[li].vertex_index]

# Rounded spring, river junction and coastal water remove exposed ribbon ends.
for index,(x,z,y,radius) in enumerate([(23,-49,24,1.6),(-70,17,-.8,2.5),(42,14,-.8,2.55)]):
    v=[(x,-z,y)]+[(x+radius*cos(i*2*pi/48),-z+radius*sin(i*2*pi/48),y) for i in range(48)]
    f=[(0,1+i,1+(i+1)%48) for i in range(48)]
    obj=mesh('LandscapeWaterPool'+str(index),v,f,WATER)
    layer=obj.data.uv_layers.new(name='UVMap')
    for poly in obj.data.polygons:
        for li in poly.loop_indices:
            p=v[obj.data.loops[li].vertex_index]
            layer.data[li].uv=((p[0]-x)/(radius*2)+.5,(p[1]+z)/(radius*2)+.5)
obj=mesh('LandscapeWaterOcean',[(-220,-220,-2.5),(220,-220,-2.5),(220,220,-2.5),(-220,220,-2.5)],[(0,1,2,3)],WATER)
layer=obj.data.uv_layers.new(name='UVMap')
for li,uv in enumerate([(0,0),(1,0),(1,1),(0,1)]):layer.data[li].uv=uv

v=[];f=[];uv=[]
for j in range(33):
    t=j/32;z=-13+3.4*t;y=13.10-13.4*t
    for i in range(17):
        u=i/16;x=14.2+(u*2-1)*(1.40+.22*t)
        v.append((x,-z-.08*sin(t*pi),y));uv.append((u,t))
for j in range(32):
    for i in range(16):
        a=j*17+i;f.append((a,a+1,a+18,a+17))
fall=mesh('LandscapeWaterfall',v,f,FALL)
layer=fall.data.uv_layers.new(name='UVMap')
for poly in fall.data.polygons:
    for li in poly.loop_indices:layer.data[li].uv=uv[fall.data.loops[li].vertex_index]

# Broken angular outcrops are anchored into continuous bedrock, without flat round caps.
for side in (-1,1):
    for i in range(17):
        x=side*(13.5+i*.75);z=-19-i*1.1
        h=height(x,z)
        if any(closest(x,z,p)[0]<w+2 for p,w in STREAMS):continue
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,location=(x,-z,h-.6))
        obj=bpy.context.object;obj.name='LandscapeOutcrop';obj.scale=(R.uniform(.7,1.4),R.uniform(1.3,2.5),R.uniform(1,3))
        obj.rotation_euler=(R.uniform(-.4,.4),R.uniform(-.3,.3),R.uniform(-.5,.5));obj.data.materials.append(ROCK)
# Batch outcrops into one mesh; terrain itself stays a continuous surface.
objects=[o for o in bpy.context.scene.objects if o.name.startswith('LandscapeOutcrop')]
if objects:
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();bpy.context.object.name='LandscapeOutcrops'

# Forest placement avoids buildings, routes, streams and the main sightlines.
trees=[]
for i in range(4000):
    x,z=R.uniform(-76,76),R.uniform(-60,58)
    if abs(x)<33 and -38<z<39:continue
    if any(closest(x,z,p)[0]<2.8 for p in TRAILS):continue
    if any(closest(x,z,p)[0]<w+1.8 for p,w in STREAMS):continue
    h=height(x,z)
    if h<-.1 or h>27:continue
    if hypot(height(x+.8,z)-h,height(x,z+.8)-h)>.8:continue
    if any(hypot(x-a[0],z-a[2])<3.7 for a in trees):continue
    trees.append([round(x,3),round(h,3),round(z,3),round(R.uniform(.75,1.3),3),R.random()*2*pi])
    if len(trees)>=150:break
meta={'terrain_vertices':len(vertices),'terrain_triangles':len(faces),'walk_triangles':len(walk),
      'sample_origin':[-150,-150],'sample_step':step,'height_samples':samples,'tree_placements':trees,
      'streams':STREAMS,'map_plan':'layout.json'}
(ROOT/'art_source/natural_city_geometry.json').write_text(json.dumps(meta,separators=(',',':'))+'\n')
(ROOT/'assets/data/city_forest.json').write_text(json.dumps(trees,separators=(',',':'))+'\n')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art_source/natural_city_terrain.blend'))
bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/city/natural_city_terrain.glb'),export_format='GLB',export_yup=True,export_cameras=False,export_lights=False,export_animations=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False)
print('NATURAL_TERRAIN',json.dumps({k:meta[k] for k in ['terrain_vertices','terrain_triangles','walk_triangles']}),'trees',len(trees))
