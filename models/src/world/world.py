# world.py Остров.json выход.jpg ширина высота x,y,z>x,y,z[@объектив] [snow]: снимок острова по настоящей расстановке игры. Координаты камеры и цели игровые: x, высота над землёй, z
import bpy,sys,json,os,math,random,runpy,re,numpy as np; from mathutils import Vector
J,out,PX,PY,cams=sys.argv[1:6]; SNOW='snow' in sys.argv[6:]; H='/tmp/claude-0/s/360014489529/scratchpad/hq/'; G='/home/user/pet-arena-legends/src/shared/'; ID=os.path.basename(J)[:-5]; J=json.load(open(J)); T=runpy.run_path(H+'../ai/c/props.py')['T']
NAMES=dict(x.split(':') for x in 'owl:Owlbear kobold:KoboldMiner rdrake:RiverDrake were:Werewolf hydra:Hydra basil:Basilisk fox:Kitsune jackal:AnubisGuard lich:Lich manti:Manticore night:Nightmare orc:OrcWarlord behem:Behemoth wyvern:Wyvern thunder:Thunderbird icebear:FrostBear titan:StormTitan turtle:DragonTurtle abyss:AbyssGuardian qilin:Qilin saber:Sabertooth rhino:RuneRhino raven:RavenPriest dknight:DeathKnight oni:OniWarlord elf:ElfRanger fairy:FairyGuard angel:WingedGuard djinn:Djinn harpy:Harpy goblin:GoblinRaider skelet:SkeletonGuard frost:FrostGiant moroz:Moroz golem:StoneGolem griffin:StormGriffin stag:CelestialStag panther:ShadowPanther serpent:SeaSerpent spirit:ForestSpirit boar:MossBoar treant:Treant toad:SwampShaman leshy:Leshy gargoyle:Gargoyle sphinx:Sphinx bdragon:BoneDragon minotaur:Minotaur salam:Salamander cerber:Cerberus phoenix:Phoenix demon:FlameLord unicorn:MoonUnicorn drake:SkyDragon wolf:AshWolf'.split()); FILES={v:k for k,v in NAMES.items()}
SNOWY='Altar Portal Fountain Stall HouseRed HouseBlue Lamp Banner TrialTower Cart Oak Pine Bush Rocks Ruin Column'.split()
#      солнце: угол к горизонту, азимут, сила, цвет; небо внизу, вверху, сила; дымка, даль
M=dict(Square=((24,130),3.2,(1,.86,.7),(.72,.80,.92),(.30,.44,.72),.8,(.80,.86,.95),420),GreenHills=((38,-40),3.6,(1,.94,.82),(.70,.82,.95),(.18,.40,.78),.8,(.72,.84,.95),480),OldForest=((22,-60),2.4,(1,.86,.62),(.45,.62,.66),(.14,.24,.40),.65,(.46,.62,.62),260),
 Ruins=((26,-45),3.6,(1,.80,.56),(.95,.80,.60),(.40,.52,.72),.75,(.93,.78,.58),380),FireMountains=((14,-60),3.0,(1,.55,.35),(.75,.32,.20),(.16,.08,.12),1.6,(.55,.24,.16),300),SkyLimit=((42,-35),3.6,(1,.95,.88),(.84,.88,1),(.30,.46,.88),.9,(.86,.90,1),620))[ID]
COL=dict(Grass=(104,158,74),LeafyGrass=(82,138,66),Ground=(146,112,78),Sand=(222,204,158),Rock=(122,122,130),Cobblestone=(168,162,154),Sandstone=(198,146,98),Limestone=(222,208,180),Mud=(84,72,56),Basalt=(62,54,60),Slate=(94,80,80),Asphalt=(134,108,94),CrackedLava=(255,110,36),Snow=(244,247,255),Ice=(150,206,250),Pavement=(232,220,196))
if SNOW: COL.update({k:(236,241,250) for k in('Grass','LeafyGrass','Ground')})
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; lin=lambda c:tuple((x/255)**2.2 for x in c); g2b=lambda x,y,z:Vector((-x,z,y))
def finish(nt,b):       # дымка: чем дальше, тем ближе к цвету неба
    L=nt.links.new; o=next(x for x in nt.nodes if x.type=='OUTPUT_MATERIAL'); c=nt.nodes.new('ShaderNodeCameraData'); m=nt.nodes.new('ShaderNodeMath'); m.operation='DIVIDE'; m.inputs[1].default_value=M[7]; L(c.outputs['View Distance'],m.inputs[0]); e=nt.nodes.new('ShaderNodeMath'); e.operation='POWER'; e.inputs[1].default_value=1.6; L(m.outputs[0],e.inputs[0]); q=nt.nodes.new('ShaderNodeMath'); q.operation='MINIMUM'; q.inputs[1].default_value=.92; L(e.outputs[0],q.inputs[0])
    em=nt.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value=(*[x**2.2 for x in M[6]],1); mx=nt.nodes.new('ShaderNodeMixShader'); L(q.outputs[0],mx.inputs[0]); L(b.outputs[0],mx.inputs[1]); L(em.outputs[0],mx.inputs[2]); L(mx.outputs[0],o.inputs[0])
def boxes():      # плоские доски с картинкой: x,y,z, ширина, высота, толщина, поворот, картинка
    for x,y,z,w,h,t,yaw,f in J.get('boxes',[]):
        from mathutils import Matrix
        me=bpy.data.meshes.new('box'); X,Z=w/2,h/2; T=t/2; co=lambda a,b,c:Vector((x,y,z))+Vector((math.cos(yaw)*a+math.sin(yaw)*c,b,-math.sin(yaw)*a+math.cos(yaw)*c))
        P=[co(a,b,c) for a,b,c in((X,-Z,-T),(-X,-Z,-T),(-X,Z,-T),(X,Z,-T),(X,-Z,T),(-X,-Z,T),(-X,Z,T),(X,Z,T))]; me.from_pydata([g2b(*q) for q in P],[],[(0,1,2,3),(4,5,6,7),(0,1,5,4),(2,3,7,6),(0,3,7,4),(1,2,6,5)])
        uv=me.uv_layers.new(); [setattr(uv.data[i],'uv',q) for i,q in enumerate(((0,0),(1,0),(1,1),(0,1)))]
        for k in range(2):
            m=bpy.data.materials.new('box'); m.use_nodes=True; b=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value=.8; b.inputs['Base Color'].default_value=(.011,.012,.027,1); me.materials.append(m)
            if k==0: n=m.node_tree.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(f); m.node_tree.links.new(n.outputs[0],b.inputs['Base Color']); m.node_tree.links.new(n.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=.7
        for i,q in enumerate(me.polygons): q.material_index=0 if i==0 else 1
        sc.collection.objects.link(bpy.data.objects.new('box',me))
SHINE=dict(Fire=185,Water=125,Air=180,Earth=150,Light=130,Shadow=-150)       # сияющие: на сколько градусов повёрнут цвет, как Data.shine
def turned(f,deg):
    from PIL import Image
    a=math.radians(deg); c,s=math.cos(a),math.sin(a); W=np.array([.3,.59,.11]); M=np.tile(W,(3,1))+c*(np.eye(3)-np.tile(W,(3,1)))+s*np.array([[-.3,-.59,.89],[.143,.14,-.283],[-.7,.59,.11]]); o=f'/tmp/claude-0/s/360014489529/scratchpad/star/aw/hue_{os.getpid()}_{os.path.basename(f)}'
    x=np.asarray(Image.open(f).convert('RGB')).astype('f4')@M.T.astype('f4'); Image.fromarray(np.clip(x,0,255).astype('u1')).save(o); im=bpy.data.images.load(o); im.pack(); os.remove(o); return im
def pbr(n,tint=None,snow=False,deg=0):       # картинки предмета или существа как в игре
    k='mat_'+n+(tint or '')+str(snow)+str(deg)
    if k in bpy.data.materials: return bpy.data.materials[k]
    m=bpy.data.materials.new(k); nt=m.node_tree; L=nt.links.new; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); m.cycles.emission_sampling='NONE'
    def t(p,data=True):
        x=nt.nodes.new('ShaderNodeTexImage'); f=f'{H}tex/x{n}2_{p}.png'; im=turned(f,deg) if deg and p=='color' else bpy.data.images.load(f,check_existing=True)
        if data: im.colorspace_settings.name='Non-Color'
        x.image=im; return x.outputs[0]
    c=t('color',False); g=t('glow')
    if snow: ge=nt.nodes.new('ShaderNodeNewGeometry'); s=nt.nodes.new('ShaderNodeSeparateXYZ'); L(ge.outputs['Normal'],s.inputs[0]); r=nt.nodes.new('ShaderNodeMapRange'); r.inputs[1].default_value=.35; r.inputs[2].default_value=.7; L(s.outputs[2],r.inputs[0]); mi=nt.nodes.new('ShaderNodeMix'); mi.data_type='RGBA'; mi.inputs[7].default_value=(.86,.9,.97,1); L(r.outputs[0],mi.inputs[0]); L(c,mi.inputs[6]); c=mi.outputs[2]
    L(c,b.inputs['Base Color']); L(t('rough'),b.inputs['Roughness']); L(t('metal'),b.inputs['Metallic'])
    nm=nt.nodes.new('ShaderNodeNormalMap'); L(t('normal'),nm.inputs['Color']); L(nm.outputs[0],b.inputs['Normal'])
    if tint: te=nt.nodes.new('ShaderNodeMix'); te.data_type='RGBA'; te.blend_type='MULTIPLY'; te.inputs[0].default_value=1; te.inputs[7].default_value=(*lin([int(tint[i:i+2],16) for i in(0,2,4)]),1); L(c,te.inputs[6]); L(te.outputs[2],b.inputs['Emission Color'])
    else: L(c,b.inputs['Emission Color'])
    mu=nt.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=4 if tint else 2; L(g,mu.inputs[0]); L(mu.outputs[0],b.inputs['Emission Strength']); finish(nt,b); return m
def prop(kind):
    k='prop_'+kind
    if k in bpy.data.meshes: return bpy.data.meshes[k]
    if kind in T:
        with bpy.data.libraries.load(f'{H}xp_{kind}2_low.blend') as (a,b): b.objects=['Body']
        me=b.objects[0].data; p=T[kind]; V=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',V); V=V.reshape(-1,3); V[:,2]-=V[:,2].min(); e=np.ptp(V,axis=0); s=1 if 'floor' in p else p['H']/e[2] if 'H' in p else p['W']/e[0] if 'W' in p else p['L']/e[1]; V[:,2]-=e[2]*(p.get('sink',0)+p.get('top',0)); me.vertices.foreach_set('co',(V*s).ravel()); me.update(); me.name=k; me.materials.clear(); me.materials.append(None); return me
    d=json.load(open(f'{H}asm_{kind}w/data.json'))['meshes']; V=[];F=[];C=[];n=0
    for q in d:
        v=np.array(q['v'])@np.array([[-1,0,0],[0,0,1],[0,1,0.]]); f=np.array(q['f'])-1; V.append(v); F.append(f+n); n+=len(v); C.append(np.array(q['col'])[np.array(q['fc'])-1].reshape(-1,3)**2.2 if q['fc'] else np.tile(lin([int(q['color'][i:i+2],16) for i in(0,2,4)]),(len(f)*3,1))*(3 if q['neon'] else 1))
    me=bpy.data.meshes.new(k); me.from_pydata(np.concatenate(V).tolist(),[],np.concatenate(F).tolist()); C=np.concatenate(C); a=me.color_attributes.new('c','FLOAT_COLOR','CORNER'); a.data.foreach_set('color',np.c_[C,np.ones(len(C))].astype('f4').ravel()); m=bpy.data.materials.new(k); nt=m.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); q=nt.nodes.new('ShaderNodeVertexColor'); q.layer_name='c'; nt.links.new(q.outputs[0],b.inputs['Base Color']); finish(nt,b); me.materials.append(m); return me
# пробуждённые: AshWolf+2, кристаллы как в Creature.luau
POSE={}; GROWN={}; MATTER=dict(Fire=('4A3A36','FF6414'),Water=('4F9CC8','1FA2FF'),Air=('C4D6DE','2CC4B4'),Earth=('84705A','52C93A'),Light=('E2BC5C','FFA41E'),Shadow=('43305F','9A40FF')); AWAKE={1:(1.1,4,.2),2:(1.2,9,.27),3:(1.7,9,.32)}
def fam(sp): t=open(G+'Data.luau').read(); i=t.index('\t'+sp+' = {'); return re.search(r'family = "(\w+)"',t[i:])[1]
def spire(f):
    if 'spire'+f in bpy.data.meshes: return bpy.data.meshes['spire'+f]
    import base64; V=[];F=[];K=[];n=0
    for i,(v,t,d) in enumerate(re.findall(r'verts = (\d+), tris = (\d+).*?data = "([^"]*)"',open(G+'Props/FxSpire.luau').read())):
        v,t=int(v),int(t); d=base64.b64decode(d); V.append(np.frombuffer(d,'<i2',v*3).reshape(-1,3)/2000*[-1,1,1]); F.append(np.frombuffer(d,'<u2',t*3,v*17).reshape(-1,3)[:,::-1]+n); K+=[i]*t; n+=v
    V=np.concatenate(V)[:,[0,2,1]]; me=bpy.data.meshes.new('spire'+f); me.from_pydata(V.tolist(),[],np.concatenate(F).tolist()); me.polygons.foreach_set('material_index',K)
    c=lin([int(MATTER[f][1][i:i+2],16) for i in(0,2,4)]); dark=tuple(((x**(1/2.2))*.5)**2.2 for x in c)
    for k,c in enumerate((dark,c)):
        m=bpy.data.materials.new(f+str(k)); b=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=.3; me.materials.append(m)
        if k: b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=3
    return me
def crystals(sp,o,stage):
    from mathutils import Matrix
    m=o.active_material.copy(); next(x for x in m.node_tree.nodes if x.type=='MATH' and x.operation=='MULTIPLY').inputs[1].default_value=2+stage*1.2; o.material_slots[0].link='OBJECT'; o.material_slots[0].material=m
    k,cnt,L=AWAKE[stage]; t=open(G+'Crystals.luau').read(); i=t.index('\t'+sp+' = {'); hg=float(re.search(r'height = ([\d.]+)',open(f'{G}Creatures/{sp}.luau').read())[1]); s,Q=POSE[sp]; o.scale=[k*q for q in o.scale]; out=[]; me=spire(fam(sp)); bpy.context.view_layer.update()
    for r,q in enumerate(re.findall(r'\{ (\d+), ([^}]*) \}',t[i:t.index('\t},',i)])[:cnt]):
        x=[float(e) for e in q[1].split(',')]; p=g2b(*x[:3])/s; d=g2b(*x[3:6]); M=Q[int(q[0])-1]; w=hg*L*x[6]/5.15; R=Matrix.Rotation(r*2.4,4,'Y')
        a=d.to_track_quat('Z','Y').to_matrix().to_4x4()@Matrix.Rotation(r*2.4,4,'Z'); c=bpy.data.objects.new('c',me); c.matrix_world=o.matrix_world@(Matrix.Translation((M@p)*s)@(M.to_3x3().to_4x4()@a)@Matrix.Scale(w,4)); sc.collection.objects.link(c); out.append((c,int(q[0])-1,p,a@Matrix.Scale(w,4)))
    return out
def pet(sp,clip='Idle:0.03'):
    k='pet_'+sp+clip
    if k in bpy.data.meshes: return bpy.data.meshes[k]
    n=FILES[sp]; hg=float(re.search(r'height = ([\d.]+)',open(f'{G}Creatures/{sp}.luau').read())[1])
    with bpy.data.libraries.load(f'{H}x{n}_rigged.blend') as (a,b): b.objects=a.objects; b.actions=[clip.split(':')[0]]
    ob=[o for o in b.objects if o]; [sc.collection.objects.link(o) for o in ob]; rig=next(o for o in ob if o.type=='ARMATURE'); parts=[o for o in ob if o.type=='MESH' and (o.parent==rig or any(m.type=='ARMATURE' for m in o.modifiers))]; top=max((o.matrix_world@v.co).z for o in parts for v in o.data.vertices)
    A=b.actions[0]; rig.animation_data_create(); rig.animation_data.action=A; rig.animation_data.action_slot=A.slots[0]; sc.frame_set(7 if clip=='Idle:0.03' else round(A.frame_range[0]+(A.frame_range[1]-A.frame_range[0])*float(clip.split(':')[1]))); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(parts[0].evaluated_get(dg)); s=hg/top; POSE[sp]=(s,[(rig.evaluated_get(dg).pose.bones[q.name].matrix@q.matrix_local.inverted()) for q in [rig.data.bones[x] for x in re.findall(r'\{ "(\w+)", \d+, -?[\d.]+, -?[\d.]+, -?[\d.]+ \}',open(f'{G}Creatures/{sp}.luau').read())]]); V=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',V); me.vertices.foreach_set('co',V*s); me.name=k; me.materials.clear(); me.materials.append(pbr(n)); [bpy.data.objects.remove(o) for o in ob]; return me
n=J['n']; R=J['reach']; h=np.array(J['h']).reshape(n,n); mt=np.array(J['m']).reshape(n,n)-1; ax=np.arange(n)*J['step']-R; X,Z=np.meshgrid(ax,ax)
def ground(x,z): i=min(max((x+R)/J['step'],0),n-1.001); j=min(max((z+R)/J['step'],0),n-1.001); a,b=int(i),int(j); u,v=i-a,j-b; return h[b,a]*(1-u)*(1-v)+h[b,a+1]*u*(1-v)+h[b+1,a]*(1-u)*v+h[b+1,a+1]*u*v
C=[]; AUTO={}
for a in cams.split(';'):
    p,_,lens=a.partition('@')
    if '>' not in p:      # Вид[:номер]: ракурс выберем сами, когда остров собран
        sp,_,k=p.partition(':'); q=[q for q in J['pets'] if q[0]==sp][int(k or 0)]; hg=float(re.search(r'height = ([\d.]+)',open(f'{G}Creatures/{sp}.luau').read())[1]); t=g2b(q[1],q[2]+hg*.52,q[3]); AUTO[len(C)]=(q,hg); C.append((t+Vector((.1,0,0)),t,float(lens or 28))); continue
    p,t=[[float(x) for x in q.split(',')] for q in p.split('>')]; C.append((g2b(p[0],ground(p[0],p[2])+p[1],p[2]),g2b(t[0],ground(t[0],t[2])+t[1],t[2]),float(lens or 28)))
co0=C[0][0]
# земля
V=np.stack([-X,Z,h],-1).reshape(-1,3); i=np.arange(n*n).reshape(n,n); F=np.stack([i[:-1,:-1],i[1:,:-1],i[1:,1:],i[:-1,1:]],-1).reshape(-1,4); me=bpy.data.meshes.new('land'); me.from_pydata(V.tolist(),[],F.tolist()); me.polygons.foreach_set('use_smooth',np.ones(len(F),bool)); rn=np.random.default_rng(3); c=np.array([lin(COL.get(x,(128,128,128))) for x in J['names']])[mt].reshape(-1,3)*rn.uniform(.86,1.12,(n*n,1)); a=me.color_attributes.new('c','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[c,np.ones(len(c))].astype('f4').ravel())
lava=np.array([x=='CrackedLava' for x in J['names']])[mt].reshape(-1).astype('f4'); a=me.attributes.new('lava','FLOAT','POINT'); a.data.foreach_set('value',lava); m=bpy.data.materials.new('land'); nt=m.node_tree; L=nt.links.new; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value=.95
q=nt.nodes.new('ShaderNodeVertexColor'); q.layer_name='c'; no=nt.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.7; no.inputs['Detail'].default_value=6; tc=nt.nodes.new('ShaderNodeTexCoord'); L(tc.outputs['Object'],no.inputs['Vector']); r=nt.nodes.new('ShaderNodeMapRange'); r.inputs[1].default_value=.3; r.inputs[2].default_value=.7; r.inputs[3].default_value=.62; r.inputs[4].default_value=1.25; L(no.outputs[0],r.inputs[0]); mu=nt.nodes.new('ShaderNodeMix'); mu.data_type='RGBA'; mu.blend_type='MULTIPLY'; mu.inputs[0].default_value=1; L(q.outputs[0],mu.inputs[6]); L(r.outputs[0],mu.inputs[7]); L(mu.outputs[2],b.inputs['Base Color']); bu=nt.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.35; L(no.outputs[0],bu.inputs['Height']); L(bu.outputs[0],b.inputs['Normal']); at=nt.nodes.new('ShaderNodeAttribute'); at.attribute_name='lava'; L(q.outputs[0],b.inputs['Emission Color']); m2=nt.nodes.new('ShaderNodeMath'); m2.operation='MULTIPLY'; m2.inputs[1].default_value=1.6; L(at.outputs['Fac'],m2.inputs[0]); L(m2.outputs[0],b.inputs['Emission Strength']); finish(nt,b); me.materials.append(m); sc.collection.objects.link(bpy.data.objects.new('land',me))
# море
bpy.ops.mesh.primitive_plane_add(size=5000,location=(0,0,J['water'])); m=bpy.data.materials.new('sea'); nt=m.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); hot=J['sea']!='Water'; sea=lin(COL.get(J['sea'],(48,132,176))); b.inputs['Base Color'].default_value=(*sea,1); b.inputs['Roughness'].default_value=.12 if not hot else .9
if J['sea']=='CrackedLava': b.inputs['Emission Color'].default_value=(*sea,1); b.inputs['Emission Strength'].default_value=1.5
no=nt.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=.35; no.inputs['Detail'].default_value=4; tc=nt.nodes.new('ShaderNodeTexCoord'); nt.links.new(tc.outputs['Object'],no.inputs['Vector']); bu=nt.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.3; nt.links.new(no.outputs[0],bu.inputs['Height']); nt.links.new(bu.outputs[0],b.inputs['Normal']); finish(nt,b); bpy.context.object.data.materials.append(m)
def put(me,x,y,z,yaw,s,mat=None):
    o=bpy.data.objects.new('o',me); o.location=g2b(x,y,z); o.rotation_euler=(0,0,yaw); o.scale=(s,)*3; sc.collection.objects.link(o)
    if mat: o.material_slots[0].link='OBJECT'; o.material_slots[0].material=mat
    return o
T.update({w+'SqA':T[w+'GreenHills'] for w in ('Floor','Seal')})   # площадь: тот же пол в своём окрасе (dye.py)
for kind,x,y,z,yaw,s,tint in J['props']:
    if all((g2b(x,y,z)-c[0]).length>M[7]*1.5 for c in C): continue
    put(prop(kind),x,y-.25,z,yaw,s,pbr('p_'+kind,tint or None,SNOW and kind in SNOWY) if kind in T else None)
    if kind=='Portal':
        me=bpy.data.meshes.get('disk')
        if not me: bpy.ops.mesh.primitive_circle_add(vertices=48,radius=4.4,fill_type='NGON'); d=bpy.context.object; me=d.data; me.name='disk'; bpy.data.objects.remove(d); me.materials.append(None)
        k='disk'+tint
        if k not in bpy.data.materials: m=bpy.data.materials.new(k); nt=m.node_tree; L=nt.links.new; o=next(q for q in nt.nodes if q.type=='OUTPUT_MATERIAL'); e=nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=(*lin([int(tint[i:i+2],16) for i in(0,2,4)]),1); e.inputs[1].default_value=1.3; tr=nt.nodes.new('ShaderNodeBsdfTransparent'); mx=nt.nodes.new('ShaderNodeMixShader'); w=nt.nodes.new('ShaderNodeTexWave'); w.wave_type='RINGS'; w.rings_direction='Z'; w.inputs['Scale'].default_value=.45; w.inputs['Distortion'].default_value=6; tc=nt.nodes.new('ShaderNodeTexCoord'); L(tc.outputs['Object'],w.inputs['Vector']); r=nt.nodes.new('ShaderNodeMapRange'); r.inputs[3].default_value=.25; r.inputs[4].default_value=.85; L(w.outputs[1],r.inputs[0]); L(r.outputs[0],mx.inputs[0]); L(tr.outputs[0],mx.inputs[1]); L(e.outputs[0],mx.inputs[2]); L(mx.outputs[0],o.inputs[0])
        d=put(me,x,y+7.1,z,yaw,1,bpy.data.materials[k]); d.rotation_euler=(math.pi/2,0,yaw)
rd=random.Random(4); PUT={}
for sp,x,y,z,yaw,s in J['pets']:
    full=sp; sp,_,clip=sp.partition('@'); sp,_,stage=sp.partition('+'); shiny=sp.endswith('!'); sp=sp.rstrip('!')
    if sp in FILES and any((g2b(x,y,z)-c[0]).length<170 for c in C): d=min((c[0] for c in C),key=lambda q:(g2b(x,y,z)-q).length)-g2b(x,y,z); PUT[full,x,z]=put(pet(sp,clip or 'Idle:0.03'),x,y,z,yaw or math.atan2(d.x,-d.y)+rd.uniform(-.7,.7),s,pbr(FILES[sp],deg=SHINE[fam(sp)]) if shiny else None); GROWN.__setitem__(full,crystals(sp,PUT[full,x,z],int(stage)) if stage else [])
w=bpy.data.worlds.new('w'); sc.world=w; nt=w.node_tree; bg=next(x for x in nt.nodes if x.type=='BACKGROUND'); tc=nt.nodes.new('ShaderNodeTexCoord'); s=nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Generated'],s.inputs[0]); cr=nt.nodes.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].color=(*[x**2.2 for x in M[3]],1); cr.color_ramp.elements[0].position=.02; cr.color_ramp.elements[1].color=(*[x**2.2 for x in M[4]],1); cr.color_ramp.elements[1].position=.5; nt.links.new(s.outputs[2],cr.inputs[0]); nt.links.new(cr.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=M[5]
l=bpy.data.lights.new('s','SUN'); l.energy=M[1]; l.color=M[2]; l.angle=.03; o=bpy.data.objects.new('s',l); o.rotation_euler=(math.radians(90-M[0][0]),0,math.radians(M[0][1])); sc.collection.objects.link(o)
if 'lamp' in J: q=bpy.data.lights.new('q','POINT'); q.energy=3400; q.color=(1,.94,.87); q.shadow_soft_size=4; q.use_shadow=False; q=bpy.data.objects.new('q',q); q.location=g2b(*J['lamp']); sc.collection.objects.link(q)
sc.render.engine='CYCLES'; sc.cycles.samples=int(os.environ.get('SPP',12)); sc.cycles.max_bounces=3; sc.cycles.transparent_max_bounces=4; sc.cycles.use_denoising=True; sc.view_settings.view_transform='Standard'; sc.render.resolution_x,sc.render.resolution_y=int(PX),int(PY); sc.render.image_settings.file_format='JPEG'; sc.render.image_settings.quality=92; sc.render.use_persistent_data=True
boxes(); bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); sun=o.matrix_world.to_3x3()@Vector((0,0,1)); sun=Vector((sun.x,sun.y,0)).normalized()
for i,(q,hg) in AUTO.items():      # чистый вид на существо, по возможности со стороны солнца
    t=C[i][1]; best=None; me=PUT[q[0],q[1],q[3]]
    for a in range(48):
        for far in (2.6,3.2):
            for up in (.12,.35):
                d=Vector((math.cos(a*math.pi/24),math.sin(a*math.pi/24),up)); p=t+d*far*hg; side=Vector((-d.y,d.x,0)); free=0
                for x,z in ((0,0),(.5,0),(-.5,0),(0,.4),(0,-.35),(.9,.1),(-.9,.1)):
                    e=t+side*x*hg+Vector((0,0,z*hg)); v=e-p; hit=sc.ray_cast(dg,p,v.normalized(),distance=v.length-hg*.55); free+=not hit[0]
                if sc.ray_cast(dg,p,Vector((0,0,-1)),distance=1.6)[0] or sc.ray_cast(dg,p+Vector((0,0,40)),Vector((0,0,-1)),distance=39)[0]: free-=2
                w=free+1.6*(Vector((d.x,d.y,0)).normalized().dot(sun))-abs(up-.12)
                if best is None or w>best[0]: best=(w,p,d,free)
    C[i]=(best[1],t,C[i][2]); d=best[2]; me.rotation_euler=(0,0,math.atan2(d.x,-d.y)+(.55 if i%2 else -.55)); print('ракурс',q[0],'чистых лучей',best[3],'из 7')
if os.environ.get('LIGHT'): exec(open(os.environ['LIGHT']).read())      # свой свет для обложки
cam=bpy.data.cameras.new('c'); cam.clip_end=4000; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
for i,(p,t,lens) in enumerate(C): cam.lens=lens; co.location=p; co.rotation_euler=(t-p).to_track_quat('-Z','Y').to_euler(); sc.render.filepath=os.path.abspath(out.replace('.jpg',f'{i}.jpg') if len(C)>1 else out); os.environ.get('FILM') or bpy.ops.render.render(write_still=True)
if os.environ.get('DEPTH'):      # второй проход: расстояние до камеры, 24 бита в цветах png, даль 200 стадов
    m=bpy.data.materials.new('z'); nt=m.node_tree; nt.nodes.clear(); o_=nt.nodes.new('ShaderNodeOutputMaterial'); e=nt.nodes.new('ShaderNodeEmission'); cd=nt.nodes.new('ShaderNodeCameraData'); dv=nt.nodes.new('ShaderNodeMath'); dv.operation='DIVIDE'; dv.inputs[1].default_value=200; nt.links.new(cd.outputs['View Z Depth'],dv.inputs[0]); nt.links.new(dv.outputs[0],e.inputs[0]); nt.links.new(e.outputs[0],o_.inputs[0])
    sc.view_layers[0].material_override=m; bg.inputs[1].default_value=0; sc.cycles.samples=1; sc.cycles.use_denoising=False; sc.view_settings.view_transform='Raw'; sc.render.image_settings.file_format='OPEN_EXR'; sc.render.image_settings.color_depth='32'; sc.cycles.pixel_filter_type='BOX'; sc.cycles.filter_width=.01
    f=os.path.abspath(out.replace('.jpg','.exr')); sc.render.filepath=f; bpy.ops.render.render(write_still=True); im=bpy.data.images.load(f); im.colorspace_settings.name='Non-Color'; w_,h_=im.size; z=np.empty(w_*h_*4,'f4'); im.pixels.foreach_get(z); z=z.reshape(h_,w_,4)[::-1,:,0]; z=np.where(z<=0,1,z).clip(0,1); q=(z*16777215).astype(np.int64)
    from PIL import Image; Image.fromarray(np.stack([q>>16,q>>8&255,q&255],-1).astype('u1')).save(out.replace('.jpg','_z.png')); os.remove(f)
if os.environ.get('FILM'): exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../fx/'+os.environ.get('FILMER','filmpets.py'))).read())      # живые существа по записи rec.luau
