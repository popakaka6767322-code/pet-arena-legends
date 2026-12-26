# meshview.py папка/Props выход.jpg имя[:цвет плит:цвет свечения[:вид]]...  вид: азимут,высота,удаление или sky
import bpy,sys,re,base64,math,numpy as np,os; from mathutils import Vector; from PIL import Image,ImageDraw
root,out,names=sys.argv[1],sys.argv[2],sys.argv[3:]; sc=bpy.context.scene; W,H=480,360; tiles=[]
def lin(h): return [ (int(h[i:i+2],16)/255)**2.2 for i in (0,2,4)]
for arg in names:
    q=arg.split(':'); n=q[0]; plate=q[1] if len(q)>1 and q[1] else 'FFFFFF'; glow=q[2] if len(q)>2 and q[2] else 'FFFFFF'; view=q[3] if len(q)>3 else '25,14,1'
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; lo,hi=np.full(3,9e9),np.full(3,-9e9)
    full=q[0]; both=[('Jaw',1),('Chin',-1)] if n=='Head' else [(n,1)]
    for n,flip in both:
     for i,m in enumerate(re.findall(r'glow = (\w+),.*?center = \{ ([^}]+) \}, size = \{ ([^}]+) \}, verts = (\d+), tris = (\d+), flat = \d+, data = "([^"]+)"',open(f'{root}/Fx{n}.luau').read())):
        g=m[0]=='true'; c=np.array([float(x) for x in m[1].split(',')]); nv,t=int(m[3]),int(m[4]); d=base64.b64decode(m[5]); V=np.frombuffer(d,'<i2',nv*3).reshape(-1,3)/2000+c; V=V*[flip,1,flip]; C=(np.frombuffer(d,'u1',nv*3,nv*6).reshape(-1,3)/255)**2.2*lin(glow if g else plate); F=np.frombuffer(d,'<u2',t*3,nv*17).reshape(-1,3); lo=np.minimum(lo,V.min(0)); hi=np.maximum(hi,V.max(0))
        me=bpy.data.meshes.new('m'); me.from_pydata([(-x,z,y) for x,y,z in V],[],F.tolist()); a=me.color_attributes.new('c','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[C,np.ones(nv)].astype('f4').ravel()); mt=bpy.data.materials.new('m'); mt.use_nodes=True; nt=mt.node_tree; o=next(x for x in nt.nodes if x.type=='OUTPUT_MATERIAL'); b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); vc=nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name='c'
        if g: e=nt.nodes.new('ShaderNodeEmission'); e.inputs[1].default_value=1.4; nt.links.new(vc.outputs[0],e.inputs[0]); s=e.outputs[0]
        else: nt.links.new(vc.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.6; s=b.outputs[0]
        mix=nt.nodes.new('ShaderNodeMixShader'); tr=nt.nodes.new('ShaderNodeBsdfTransparent'); ge=nt.nodes.new('ShaderNodeNewGeometry'); nt.links.new(ge.outputs['Backfacing'],mix.inputs[0]); nt.links.new(s,mix.inputs[1]); nt.links.new(tr.outputs[0],mix.inputs[2]); nt.links.new(mix.outputs[0],o.inputs[0]); me.materials.append(mt); ob=bpy.data.objects.new('m',me); sc.collection.objects.link(ob)
    cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.16,.18,.22,1); L=bpy.data.lights.new('l','SUN'); L.energy=3; lo_=bpy.data.objects.new('l',L); lo_.rotation_euler=(.7,.2,2.6); sc.collection.objects.link(lo_)
    if view.startswith('sky'): e=float(view[3:] or 45); co.location=(0,0,-.6); D=Vector((0,-math.cos(math.radians(e)),math.sin(math.radians(e)))); cam.angle=math.radians(95)
    else:
        az,el,k=[float(x) for x in view.split(',')]; c=(lo+hi)/2; r=np.linalg.norm(hi-lo)/2; D=Vector((math.sin(math.radians(az))*math.cos(math.radians(el)),math.cos(math.radians(az))*math.cos(math.radians(el)),-math.sin(math.radians(el)))); D.y*=-1; cam.angle=math.radians(40); co.location=Vector((-c[0],c[2],c[1]))-D*r*2.7*k
    co.rotation_euler=D.to_track_quat('-Z','Y').to_euler(); sc.render.engine='CYCLES'; sc.cycles.samples=8; sc.cycles.use_denoising=False; sc.cycles.max_bounces=2; sc.cycles.transparent_max_bounces=12; sc.view_settings.view_transform='Standard'; sc.render.resolution_x,sc.render.resolution_y=W,H; sc.render.filepath='/tmp/claude-0/s/360014489529/scratchpad/fx/mv_'+str(os.getpid())+'.png'; bpy.ops.render.render(write_still=True); im=Image.open(sc.render.filepath).convert('RGB'); ImageDraw.Draw(im).text((8,4),n,fill=(120,255,120),font_size=22); tiles.append(im.copy())
c=4; S=Image.new('RGB',(W*c,H*-(-len(tiles)//c)))
for i,t in enumerate(tiles): S.paste(t,(i%c*W,i//c*H))
S.save(out,quality=88); print(S.size)
