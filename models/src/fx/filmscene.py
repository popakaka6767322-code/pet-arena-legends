# Продолжение world.py: сцена целиком в Cycles. Камера, угол, свет и детали берутся по кадрам из записи rec.luau. FILM, OUT_DIR, ONLY=номера кадров через запятую (по умолчанию все), PART=i/n для запуска частями
import OpenEXR,time,base64; from mathutils import Matrix; from PIL import Image; from scipy.ndimage import gaussian_filter
REC=json.load(open(os.environ['FILM'])); FR=REC['frames']; DIR=os.path.abspath(os.environ['OUT_DIR']); os.makedirs(DIR,exist_ok=True)
pick=[int(x) for x in os.environ['ONLY'].split(',')] if os.environ.get('ONLY') else list(range(len(FR))); a_,b_=[int(x) for x in os.environ.get('PART','0/1').split('/')]; pick=pick[a_::b_]
GM=Matrix(((-1,0,0),(0,0,1),(0,1,0))); LN=lambda c: tuple(max(0,x)**2.2 for x in c)
def cf(c): R=GM@Matrix((c[3:6],c[6:9],c[9:12]))@GM.transposed(); return Matrix.Translation(g2b(*c[:3]))@R.to_4x4()
def cam_(c): return Matrix.Translation(g2b(*c[:3]))@(GM@Matrix((c[3:6],c[6:9],c[9:12]))).to_4x4()
# ---- существа ----
LIVE=[]; p_sp=[q[0] for q in J['pets']]
for (sp,x,y,z,yaw,s) in J['pets']:
    n=FILES[sp]; hg=float(re.search(r'height = ([\d.]+)',open(f'{G}Creatures/{sp}.luau').read())[1])
    with bpy.data.libraries.load(f'{H}x{n}_rigged.blend') as (a,b): b.objects=a.objects; names=list(a.actions); b.actions=a.actions
    ob=[o for o in b.objects if o]; [sc.collection.objects.link(o) for o in ob]; rig=next(o for o in ob if o.type=='ARMATURE'); parts=[o for o in ob if o.type=='MESH' and (o.parent==rig or any(m.type=='ARMATURE' for m in o.modifiers))]; top=max((o.matrix_world@v.co).z for o in parts for v in o.data.vertices)
    for o in ob: o.hide_render=True
    if not rig.animation_data: rig.animation_data_create()
    m=PUT[sp,x,z].active_material; LIVE.append(dict(o=PUT[sp,x,z],mat=m,mul=next(q for q in m.node_tree.nodes if q.type=='MATH' and q.operation=='MULTIPLY'),rig=rig,part=parts[0],s=hg/top,act=dict(zip(names,b.actions))))
def pose(L,p,glow):
    x,y,z,yaw,clip,t,c=p; A=L['act'][clip]; ad=L['rig'].animation_data; ad.action=A; ad.action_slot=A.slots[0]; f=min(t*30,A.frame_range[1]); sc.frame_set(int(f),subframe=f%1); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(L['part'].evaluated_get(dg)); V=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',V); me.vertices.foreach_set('co',V*L['s']); me.materials.clear(); me.materials.append(L['mat']); old=L['o'].data; L['o'].data=me; c=list(c); c[1]-=.3; L['o'].matrix_world=cf(c); L['mul'].inputs[1].default_value=glow
    if old.users==0: bpy.data.meshes.remove(old)
# ---- детали эффектов: цвет и прозрачность берутся у самого предмета ----
def stuff(name,neon):
    m=bpy.data.materials.new(name); nt=m.node_tree; L=nt.links.new; N=nt.nodes.new; o=next(q for q in nt.nodes if q.type=='OUTPUT_MATERIAL'); b=next(q for q in nt.nodes if q.type=='BSDF_PRINCIPLED'); vc=N('ShaderNodeVertexColor'); vc.layer_name='c'; oi=N('ShaderNodeObjectInfo'); mx=N('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; L(vc.outputs[0],mx.inputs[6]); L(oi.outputs['Color'],mx.inputs[7])
    if neon: e=N('ShaderNodeEmission'); L(mx.outputs[2],e.inputs[0]); e.inputs[1].default_value=2.; sh=e.outputs[0]
    else: L(mx.outputs[2],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.62; sh=b.outputs[0]
    tr=N('ShaderNodeBsdfTransparent'); ge=N('ShaderNodeNewGeometry'); inv=N('ShaderNodeMath'); inv.operation='SUBTRACT'; inv.inputs[0].default_value=1; L(ge.outputs['Backfacing'],inv.inputs[1]); mu=N('ShaderNodeMath'); mu.operation='MULTIPLY'; L(inv.outputs[0],mu.inputs[0]); L(oi.outputs['Alpha'],mu.inputs[1]); mix=N('ShaderNodeMixShader'); L(mu.outputs[0],mix.inputs[0]); L(tr.outputs[0],mix.inputs[1]); L(sh,mix.inputs[2]); L(mix.outputs[0],o.inputs[0]); m.cycles.emission_sampling='NONE'; return m
MT={True:stuff('fx_neon',True),False:stuff('fx_lit',False)}; GEO={}
def geo(name,neon):
    k=(name,neon)
    if k in GEO: return GEO[k]
    me=bpy.data.meshes.new(name)
    if '/' in name:
        f,i=name.split('/'); q=re.findall(r'size = \{ ([^}]+) \}, verts = (\d+), tris = (\d+), flat = \d+, data = "([^"]+)"',open(f'{G}Props/{f}.luau').read())[int(i)-1]; size=[float(x) for x in q[0].split(',')]; n,t=int(q[1]),int(q[2]); d=base64.b64decode(q[3]); V=np.frombuffer(d,'<i2',n*3).reshape(-1,3)/2000; C=np.frombuffer(d,'u1',n*3,n*6).reshape(-1,3)/255; F=np.frombuffer(d,'<u2',t*3,n*17).reshape(-1,3)
    else: size=[1,1,1]; V=np.array([[x,y,z] for x in(-.5,.5) for y in(-.5,.5) for z in(-.5,.5)]); F=np.array([(0,1,3),(0,3,2),(4,6,7),(4,7,5),(0,4,5),(0,5,1),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)]); C=np.ones((8,3))
    me.from_pydata((V@np.array(GM.transposed())).tolist(),[],F.tolist()); a=me.color_attributes.new('c','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[C**2.2,np.ones(len(C))].astype('f4').ravel()); me.materials.append(MT[neon]); GEO[k]=(me,size); return GEO[k]
POOL=[]
def parts(P):
    for o in POOL: o.hide_render=True
    for i,(name,size,c,col,tr,mat) in enumerate(P):
        neon=mat in('Neon','ForceField'); me,s=geo(name,neon)
        if i>=len(POOL): o=bpy.data.objects.new('fx',me); sc.collection.objects.link(o); o.visible_shadow=False; o.visible_diffuse=False; o.visible_glossy=False; POOL.append(o)
        o=POOL[i]; o.data=me; o.hide_render=False; o.color=(*LN(col),1-tr); k=[a/b for a,b in zip(size,s)]; o.matrix_world=cf(c)@Matrix.Diagonal((k[0],k[2],k[1],1))
LAMPS=[]
for i in range(14):
    q=bpy.data.lights.new('fx','POINT'); q.use_shadow=False; q.shadow_soft_size=.6; q=bpy.data.objects.new('fx',q); q.hide_render=True; sc.collection.objects.link(q); LAMPS.append(q)
def lamps(P):
    P=sorted(P,key=lambda l:-l[2]*l[3]**2)[:14]
    for i,q in enumerate(LAMPS):
        q.hide_render=i>=len(P)
        if i<len(P): at,c,b,r=P[i]; q.location=g2b(*at); q.data.color=LN(c); q.data.energy=1545*b*(r/45)**2
sun=next(o for o in bpy.data.objects if o.type=='LIGHT' and o.data.type=='SUN'); SUN0=sun.data.energy; EL=cr.color_ramp.elements; SKY0=[tuple(e.color) for e in EL]
def light(f):
    sun.data.energy=SUN0*f['sun']
    for e,c in zip(EL,SKY0): e.color=(*[a*b**2.2 for a,b in zip(c,f['sky'])],1)
vl=sc.view_layers[0]; vl.use_pass_z=True; sc.render.image_settings.media_type='MULTI_LAYER_IMAGE' if hasattr(sc.render.image_settings,'media_type') else sc.render.image_settings.media_type; sc.render.image_settings.file_format='OPEN_EXR_MULTILAYER'; sc.render.image_settings.color_depth='32'; sc.cycles.transparent_max_bounces=16; cam.sensor_fit='VERTICAL'; cam.clip_start=.1; T0=time.time(); lst=lambda q: q if isinstance(q,list) else []
for n_,k in enumerate(pick):
    f=FR[k]; [pose(L,p,f['glow'] if p_sp[i]=='AshWolf' else 2) for i,(L,p) in enumerate(zip(LIVE,f['pets']))]; parts(lst(f['parts'])); lamps(lst(f['lights'])); light(f); co.rotation_mode='QUATERNION'; co.matrix_world=cam_(f['cam'][0]); cam.angle=math.radians(f['cam'][1])
    t=f'{DIR}/t{a_}.exr'; sc.render.filepath=t; bpy.ops.render.render(write_still=True); ch={n:c for p in OpenEXR.File(t).parts for n,c in p.channels.items()}; c=next(c for n,c in ch.items() if 'Combined' in n).pixels[...,:3].astype('f4'); z=next(c for n,c in ch.items() if 'Depth' in n).pixels; z=z[...,0] if z.ndim==3 else z
    h=c.shape[0]; hot=np.maximum(c-1.02,0); hot=np.minimum(hot,4); gl=sum(gaussian_filter(hot,(h*r,h*r,0))*w for r,w in ((.006,.5),(.018,.42),(.05,.38))); c=np.clip(c+gl,0,1); c=np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055); z=np.clip(z/200,0,1)
    Image.fromarray((c*255+.5).astype('u1')).save(f'{DIR}/{k:03d}.jpg',quality=94); q=(z.astype('f8')*16777215).astype(np.int64); Image.fromarray(np.stack([q>>16,q>>8&255,q&255],-1).astype('u1')).save(f'{DIR}/{k:03d}_z.png',compress_level=1)
    if n_ in (0,2,10,40): print('кадр',n_,'из',len(pick),f'{time.time()-T0:.0f} с',flush=True)
