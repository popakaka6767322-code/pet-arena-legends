# asm.py папка выход.png азимут размер [x,y,z,расстояние]: рисует то, что собрал asm.luau, материалами как в Roblox
import bpy,sys,json,math,os,numpy as np; from mathutils import Vector
D,out,az,n=sys.argv[1:5]; J=json.load(open(D+'/data.json')); bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; P=[]; IM={}
for k,z in J['images'].items(): a=np.fromfile(f'{D}/{k}','u1').reshape(z,z,4)[::-1].astype('f4')/255; im=bpy.data.images.new(k,z,z,is_data=k!='ColorMap'); im.pixels.foreach_set(a.ravel()); im.update(); IM[k]=im
def mat(d):
    m=bpy.data.materials.new('m'); m.cycles.emission_sampling='NONE'; nt=m.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); L=nt.links.new; b.inputs['Roughness'].default_value=.5; h=[int(d['color'][i:i+2],16)/255 for i in (0,2,4)]; h=[c**2.2 for c in h]+[1]
    if d['neon']: b.inputs['Emission Color'].default_value=h; b.inputs['Emission Strength'].default_value=1.4; b.inputs['Base Color'].default_value=h
    elif d['fc']: a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='c'; L(a.outputs[0],b.inputs['Base Color'])
    elif IM:
        def t(k): x=nt.nodes.new('ShaderNodeTexImage'); x.image=IM[k]; y=nt.nodes.new('ShaderNodeSeparateColor'); L(x.outputs[0],y.inputs[0]); return x.outputs[0] if k in('ColorMap','NormalMap') else y.outputs[0]
        q=t('ColorMap'); L(q,b.inputs['Base Color']); te=nt.nodes.new('ShaderNodeMix'); te.data_type='RGBA'; te.blend_type='MULTIPLY'; te.inputs[0].default_value=1; te.inputs[7].default_value=[(int((J.get('tint') or 'ffffff')[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]; L(q,te.inputs[6]); L(te.outputs[2],b.inputs['Emission Color']); L(t('RoughnessMap'),b.inputs['Roughness']); mu=nt.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=J.get('strength',2); L(t('EmissiveMask'),mu.inputs[0]); L(mu.outputs[0],b.inputs['Emission Strength'])
        nm=nt.nodes.new('ShaderNodeNormalMap'); L(t('NormalMap'),nm.inputs['Color']); L(nm.outputs[0],b.inputs['Normal'])
        if 'MetalnessMap' in IM: L(t('MetalnessMap'),b.inputs['Metallic'])
    return m
R=np.array([[-1,0,0],[0,0,1],[0,1,0.]])
for d in J['meshes']:
    V=np.array(d['v'])@R; F=np.array(d['f'])-1; me=bpy.data.meshes.new('m'); me.from_pydata(V.tolist(),[],F.tolist()); s=np.arange(len(F))<len(F)-d['flat']; me.polygons.foreach_set('use_smooth',s); P.append(V)
    if d['fuv']: uv=np.array(d['uv'])[np.array(d['fuv'])-1].reshape(-1,2); uv[:,1]=1-uv[:,1]; me.uv_layers.new(name='uv').data.foreach_set('uv',uv.ravel().astype('f4'))
    if d['fc']: c=np.array(d['col'])[np.array(d['fc'])-1].reshape(-1,3)**2.2; a=me.color_attributes.new('c','FLOAT_COLOR','CORNER'); a.data.foreach_set('color',np.c_[c,np.ones(len(c))].astype('f4').ravel())
    me.materials.append(mat(d)); bpy.context.collection.objects.link(bpy.data.objects.new('m',me))
C=json.load(open(D+'/centers.json')) if os.path.exists(D+'/centers.json') else None
V=np.concatenate(P); LO,HI=V.min(0),V.max(0); t=Vector((LO+HI)/2); d=max(1.75*float(np.linalg.norm(HI-LO)),2.35*float(HI[2]-LO[2]))
if len(sys.argv)>5: q=[float(x) for x in sys.argv[5].split(',')]; t=Vector(q[:3]); d=q[3]
bpy.ops.mesh.primitive_plane_add(size=400,location=(0,0,LO[2])); g=bpy.data.materials.new('g'); b=next(x for x in g.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=(.16,.155,.17,1); b.inputs['Roughness'].default_value=.9; bpy.context.object.data.materials.append(g)
w=bpy.data.worlds.new('w'); sc.world=w; bg=next(x for x in w.node_tree.nodes if x.type=='BACKGROUND'); bg.inputs[0].default_value=(.42,.5,.68,1); bg.inputs[1].default_value=.7
def sun(rot,e,col): l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=col; l.angle=.08; o=bpy.data.objects.new('s',l); o.rotation_euler=[math.radians(a) for a in rot]; sc.collection.objects.link(o)
sun((50,0,-30),3.4,(1,.93,.82)); sun((62,0,160),1.6,(.7,.85,1))
cam=bpy.data.cameras.new('c'); cam.lens=70; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; a=math.radians(float(az)); e=math.radians(8); co.location=t+Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))*d; co.rotation_euler=(t-co.location).to_track_quat('-Z','Y').to_euler()
sc.render.engine='CYCLES'; sc.cycles.samples=14; sc.cycles.max_bounces=3; sc.cycles.use_denoising=True; sc.view_settings.view_transform='Standard'; sc.render.resolution_x=sc.render.resolution_y=int(n); sc.render.filepath=os.path.abspath(out); bpy.ops.render.render(write_still=True)
