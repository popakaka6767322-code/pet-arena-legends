# look.py модуль выход.png азимут [размер] [увеличение x,y,z,расстояние]: лепка как есть
import bpy,sys,math,numpy as np,glob; from mathutils import Vector
N,out,az=sys.argv[1:4]; n=int(sys.argv[4]) if len(sys.argv)>4 else 900; z=[float(x) for x in sys.argv[5].split(',')] if len(sys.argv)>5 and ',' in sys.argv[5] else None
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; P=[]
def mat(cl):
    m=bpy.data.materials.new('m'); nt=m.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='c'; e=nt.nodes.new('ShaderNodeVertexColor'); e.layer_name='m'; sp=nt.nodes.new('ShaderNodeSeparateColor'); mu=nt.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=2.2
    L=nt.links.new; L(a.outputs[0],b.inputs['Base Color']); L(e.outputs[0],sp.inputs[0]); L(sp.outputs[0],b.inputs['Roughness']); L(sp.outputs[1],b.inputs['Metallic']); L(a.outputs[0],b.inputs['Emission Color']); L(sp.outputs[2],mu.inputs[0]); L(mu.outputs[0],b.inputs['Emission Strength'])
    if cl: b.inputs['Base Color'].default_value=(.4,.38,.38,1); [nt.links.remove(l) for l in list(nt.links) if l.to_socket==b.inputs['Base Color'] or l.to_socket==b.inputs['Emission Strength']]; b.inputs['Emission Strength'].default_value=0
    return m
M=mat('clay' in sys.argv)
lin=lambda c: np.where(c>.04,((c+.055)/1.055)**2.4,c/12.92)
LOW='low' in sys.argv
if LOW:
    with bpy.data.libraries.load(__import__('os').path.abspath(N+'_low.blend')) as (a,b): b.objects=a.objects
    for o in b.objects: bpy.context.collection.objects.link(o); P.append(np.array([v.co for v in o.data.vertices]))
for f in [] if LOW else sorted(glob.glob(f'hi/{N}_*.npz')):
    d=np.load(f); V,F=d['V'],d['F']; P.append(V); me=bpy.data.meshes.new('m'); me.vertices.add(len(V)); me.vertices.foreach_set('co',V.ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.ravel().astype('i4')); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',np.arange(0,F.size,3,dtype='i4')); me.update(calc_edges=True); me.polygons.foreach_set('use_smooth',np.ones(len(F),bool))
    for k,v in (('c',lin(d['c'])),('m',d['m'])): a=me.color_attributes.new(k,'FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[v,np.ones(len(V))].astype('f4').ravel())
    me.materials.append(M); bpy.context.collection.objects.link(bpy.data.objects.new('m',me))
V=np.concatenate(P); LO,HI=V.min(0),V.max(0); t=Vector((LO+HI)/2); d=2.05*float(np.linalg.norm(HI-LO))
if z: t=Vector(z[:3]); d=z[3]
bpy.ops.mesh.primitive_plane_add(size=400,location=(0,0,min(0,LO[2]))); g=bpy.data.materials.new('g'); b=next(x for x in g.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=(.16,.155,.17,1); b.inputs['Roughness'].default_value=.9; bpy.context.object.data.materials.append(g)
w=bpy.data.worlds.new('w'); sc.world=w; bg=next(x for x in w.node_tree.nodes if x.type=='BACKGROUND'); bg.inputs[0].default_value=(.42,.5,.68,1); bg.inputs[1].default_value=.7
def sun(rot,e,col): l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=col; l.angle=.08; o=bpy.data.objects.new('s',l); o.rotation_euler=[math.radians(a) for a in rot]; sc.collection.objects.link(o)
sun((50,0,-30),3.4,(1,.93,.82)); sun((62,0,160),1.6,(.7,.85,1))
cam=bpy.data.cameras.new('c'); cam.lens=70; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; a=math.radians(float(az)); e=math.radians(8); co.location=t+Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))*d; co.rotation_euler=(t-co.location).to_track_quat('-Z','Y').to_euler()
sc.render.engine='CYCLES'; sc.cycles.samples=14; sc.cycles.max_bounces=3; sc.cycles.use_denoising=True; sc.view_settings.view_transform='Standard'; sc.render.resolution_x=sc.render.resolution_y=n; sc.render.filepath=out if out[0]=='/' else '//'+out; sc.render.filepath=__import__('os').path.abspath(out); bpy.ops.render.render(write_still=True)
