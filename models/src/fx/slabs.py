# blender -b --factory-startup -P src/fx/slabs.py -- папка [номер рисунка]
# Каменные пласты для голема: связки базальтовых столбов, отдельные плиты, щебень. Форма, картинка и рельеф считаются здесь же.
# В папке останутся Slabs.blend и Slabs-Color/Normal/Roughness.png, дальше их переносит в игру world/location.py (имя FxSlabs, начало Slabs).
# Piece1..3 высокие связки, 4..5 плиты, 6 низкий гребень, 7..9 обломки. GlowN: свет в щелях куска N. Ноль внизу посередине, самый высокий около 10.
import bpy,bmesh,sys,os,math,numpy as np
from mathutils import Vector,Matrix
OUT,*more=sys.argv[sys.argv.index('--')+1:]; rng=np.random.default_rng(int(more[0]) if more else 4); u=rng.uniform
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
sc=bpy.context.scene
def column(bm,at,wide,tall,slant,deep=-.9):   # столб из двух-трёх глыб: они чуть сдвинуты и повёрнуты, верх сколот наискось
    n=int(rng.integers(5,7)); q0=u(0,6.28); stack=[deep]+[tall*x for x in (() if tall<3 else (u(.42,.62),) if tall<6.5 else (u(.34,.66),))]+[tall]
    for k,(low,high) in enumerate(zip(stack,stack[1:])):
        shove=Vector((u(-1,1),u(-1,1),0))*wide*.06*(k>0); block(bm,Vector(at)+shove,wide*(1-.07*k)*u(.98,1.02),low-.5*wide*(k>0),high,slant if high==tall else None,n,q0+u(-.07,.07)*(k>0))
def block(bm,at,wide,low,tall,slant,n,q0):
    deep=low
    q=[q0+(i+u(-.22,.22))*2*math.pi/n for i in range(n)]; r=[wide*u(.84,1.12) for _ in range(n)]
    b=bmesh.new(); levels=[deep,(deep+tall)/2+u(-.1,.1)*(tall-deep),tall*1.25+.4]; rows=[]
    for k,z in enumerate(levels):
        grow=1+.12*max(0,1-max(0,z)/9); off=Vector((u(-.05,.05),u(-.05,.05),0))*wide*(k==1)
        rows.append([b.verts.new(Vector((math.cos(a)*x*grow*u(.97,1.03),math.sin(a)*x*grow*u(.97,1.03),z))+off) for a,x in zip(q,r)])
    for a,c in zip(rows,rows[1:]):
        for i in range(n): b.faces.new((a[i],a[(i+1)%n],c[(i+1)%n],c[i]))
    b.faces.new(rows[-1]); b.faces.new(rows[0][::-1]); b.normal_update()
    def cut(p,no):
        g=b.verts[:]+b.edges[:]+b.faces[:]; c=bmesh.ops.bisect_plane(b,geom=g,plane_co=p,plane_no=no,clear_outer=True)
        e=[x for x in c['geom_cut'] if isinstance(x,bmesh.types.BMEdge)]; bmesh.ops.contextual_create(b,geom=e); b.normal_update()
    a,s=slant or (u(0,6.28),u(0,.10)); cut(Vector((0,0,tall)),Vector((math.cos(a)*s,math.sin(a)*s,1)).normalized())
    for _ in range(int(rng.integers(2,4)) if slant else 1):   # сколы у верхних углов и по рёбрам
        a=u(0,6.28); h=tall-(tall-max(0,deep))*(u(0,.3) if slant else -.02); cut(Vector((math.cos(a)*wide*.82,math.sin(a)*wide*.82,h)),Vector((math.cos(a),math.sin(a),u(.5,1.6))).normalized())
    for _ in range(2): a=u(0,6.28); cut(Vector((math.cos(a)*wide*.93,math.sin(a)*wide*.93,0)),Vector((math.cos(a),math.sin(a),u(-.05,.08))).normalized())
    bmesh.ops.remove_doubles(b,verts=b.verts,dist=.03*wide); bmesh.ops.bevel(b,geom=b.edges[:],offset=.05*wide,segments=1,affect='EDGES',clamp_overlap=True)
    m=bpy.data.meshes.new('x'); b.to_mesh(m); b.free(); m.transform(Matrix.Translation(Vector(at))); bm.from_mesh(m); bpy.data.meshes.remove(m)
def spark(bm,at,long,wide):   # светящийся клин в щели: снизу толще, к верху сходит на нет
    k=5; p=[Vector(at)+Vector((u(-.07,.07)*(i>0),u(-.05,.05)*(i>0),-.6+(long+.6)*i/(k-1))) for i in range(k)]; rows=[]
    for i,c in enumerate(p): w=wide*(1-i/(k-1))**.6; rows.append([bm.verts.new(c+Vector(v)*w) for v in ((1,0,0),(0,1,0),(-1,0,0),(0,-1,0))] if i<k-1 else [bm.verts.new(c)])
    for a,c in zip(rows,rows[1:]):
        for i in range(4): bm.faces.new((a[i],a[(i+1)%4],c[(i+1)%4],c[i]) if len(c)>1 else (a[i],a[(i+1)%4],c[0]))
def obj(name,bm,x):
    m=bpy.data.meshes.new(name); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]); bm.to_mesh(m); bm.free(); o=bpy.data.objects.new(name,m); o.location.x=x; sc.collection.objects.link(o); return o
P=[]
def bundle(i,items,glow):   # items: (вбок, вглубь, ширина, высота, куда скос, крутизна)
    b=bmesh.new()
    for x,y,w,h,a,k in items: column(b,(x,y,0),w,h,(a,k))
    P.append(obj(f'Piece{i}',b,i*16))
    if glow:
        g=bmesh.new()
        for (x0,y0,w0,h0,*_),(x1,y1,w1,h1,*_) in zip(items,items[1:]):
            s=w0/(w0+w1); mx,my=x0+(x1-x0)*s,y0+(y1-y0)*s; d=Vector((y1-y0,x0-x1,0)).normalized(); edge=.55*min(w0,w1)
            for side in (1,-1): spark(g,Vector((mx,my,0))+d*side*edge,min(h0,h1)*u(.35,.62),u(.16,.26))
        for x,y,w,h,*_ in items[::2]: a=u(0,6.28); spark(g,(x+math.cos(a)*w*1.02,y+math.sin(a)*w*1.02,0),h*u(.14,.26),u(.13,.2))
        o=obj(f'Glow{i}',g,i*16); o.data.uv_layers.new()
bundle(1,[(-2.3,.25,1.05,5.6,2.6,.6),(-.75,-.2,1.2,8.7,2.2,.45),(.95,.15,1.25,10.2,.5,.55),(2.5,-.1,.95,7.1,.3,.8)],1)
bundle(2,[(-1.5,.1,1.3,9.4,2.9,.5),(.35,-.35,1.0,6.6,-1.2,.5),(1.75,.3,1.1,8.2,.2,.7)],1)
bundle(3,[(-2.6,0,1.0,4.2,2.8,.7),(-1.1,.35,1.1,6.3,2.2,.5),(.5,-.2,1.3,7.6,.9,.5),(2.1,.25,1.0,5.3,.1,.8),(3.3,-.15,.8,3.1,.2,.9)],1)
bundle(4,[(-.75,.05,1.35,8.8,2.7,.75),(.95,-.05,1.2,6.9,.2,.6)],1)
bundle(5,[(0,0,1.55,7.8,.6,.7),(1.35,.55,.8,4.4,.3,.9)],1)
bundle(6,[(-3.1,.1,.95,1.9,2.9,.8),(-1.5,-.2,1.15,3.1,2.4,.5),(.2,.2,1.25,2.4,-.9,.5),(1.8,-.15,1.1,3.4,.5,.6),(3.1,.2,.85,1.7,.1,.9)],1)
for i,(w,h) in enumerate(((1.0,1.9),(.85,2.5),(1.1,1.5))):   # обломки: короткие столбы, сколотые и снизу. Ноль посередине
    b=bmesh.new(); column(b,(0,0,0),w,h,(u(0,6.28),.8),deep=0); bmesh.ops.translate(b,verts=b.verts,vec=(0,0,-h*.42)); bmesh.ops.scale(b,verts=b.verts,vec=(1,u(.75,.95),1)); P.append(obj(f'Piece{7+i}',b,(7+i)*16))
for o in P:
    for f in o.data.polygons: f.use_smooth=False
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in P]; bpy.context.view_layer.objects.active=P[0]
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(50),island_margin=.002,area_weight=.3,scale_to_bounds=False); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.003); bpy.ops.object.mode_set(mode='OBJECT')
# --- раскраска: тёмный сланец, светлые сбитые рёбра, глубокие тени в щелях, слои поперёк, у корней бирюзовый отсвет и пыль
ma=bpy.data.materials.new('Slabs'); ma.use_nodes=True; N=ma.node_tree.nodes; K=ma.node_tree.links; N.clear()
def node(t,**k):
    n=N.new('ShaderNode'+t)
    for a,v in k.items():
        if a[0]=='i' and a[1:].isdigit(): (K.new(v,n.inputs[int(a[1:])]) if isinstance(v,bpy.types.NodeSocket) else setattr(n.inputs[int(a[1:])],'default_value',v))
        else: setattr(n,a,v)
    return n
def math_(op,a,b=0.,c=0.): return node('Math',operation=op,i0=a,i1=b,i2=c).outputs[0]
def lerp(x,a,b,lo,hi): return node('MapRange',i0=x,i1=float(a),i2=float(b),i3=float(lo),i4=float(hi)).outputs[0]
def mix(f,a,b,blend='MIX'): n=node('Mix',data_type='RGBA',blend_type=blend,clamp_factor=True); [K.new(v,n.inputs[i]) if isinstance(v,bpy.types.NodeSocket) else setattr(n.inputs[i],'default_value',v) for i,v in ((0,f),(6,a),(7,b))]; return n.outputs[2]
col=lambda h: (*[((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)],1)
geo=node('NewGeometry'); tex=node('TexCoord'); pos=tex.outputs['Object']; z=node('SeparateXYZ',i0=pos).outputs[2]; info=node('ObjectInfo')
shift=node('VectorMath',operation='ADD',i0=pos,i1=node('CombineXYZ',i0=math_('MULTIPLY',info.outputs['Random'],90.)).outputs[0]).outputs[0]
def noise(scale,detail=5.,stretch=(1,1,1)): return node('TexNoise',i0=node('Mapping',i0=shift,i3=stretch).outputs[0],i2=scale,i3=detail,i4=.6).outputs[0]
big,fine,strata,streak=noise(.5),noise(3.2,8.),noise(1.0,4.,(.25,.25,1.9)),noise(1.5,5.,(1.6,1.6,.12))
ao=node('AmbientOcclusion',samples=16,i1=1.6).outputs['AO']; near=node('AmbientOcclusion',samples=16,i1=.35).outputs['AO']
bev=node('Bevel',samples=8,i0=.11); edge=math_('SUBTRACT',1.,node('VectorMath',operation='DOT_PRODUCT',i0=bev.outputs[0],i1=geo.outputs['Normal']).outputs['Value'])
edge=math_('MULTIPLY',lerp(edge,.02,.16,0,1),lerp(ao,.45,.85,0,1))
up=node('SeparateXYZ',i0=geo.outputs['Normal']).outputs[2]
c=mix(lerp(big,.3,.7,0,1),col('222C33'),col('364149')); c=mix(lerp(strata,.42,.62,0,.75),c,col('4A5258')); c=mix(lerp(streak,.48,.66,0,.75),c,col('141C22')); c=mix(lerp(fine,.52,.74,0,.5),c,col('5F686C'))
face=node('VectorMath',operation='DOT_PRODUCT',i0=geo.outputs['True Normal'],i1=(-.55,-.62,.56)).outputs['Value']; c=mix(lerp(face,.1,1,0,.5),c,col('7E8B90')); c=mix(lerp(face,.05,-.8,0,.72),c,col('0E151B'))
chip=node('TexVoronoi',feature='F1',distance='CHEBYCHEV',i0=shift,i2=1.1).outputs['Color']; chip=node('SeparateColor',i0=chip).outputs[0]; c=mix(lerp(chip,.62,.64,0,.35),c,col('596469')); c=mix(lerp(chip,.25,.23,0,.4),c,col('161F25'))
c=mix(lerp(big,.56,.72,0,.35),c,col('4A4250'))   # местами холодный сиреневый, чтобы камень не был серым
c=mix(lerp(up,.25,.9,0,.75),c,col('6C7A80')); c=mix(math_('MULTIPLY',edge,lerp(fine,.38,.56,.1,1)),c,col('B4C2C2'))
c=mix(lerp(near,.2,.95,.88,0),c,col('0C1318')); c=mix(lerp(ao,.15,.9,.72,0),c,col('121B21'))
crack=node('TexVoronoi',feature='DISTANCE_TO_EDGE',i0=node('Mapping',i0=node('VectorMath',operation='ADD',i0=shift,i1=node('VectorMath',operation='SCALE',i0=node('TexNoise',i0=shift,i2=1.3).outputs[1],i3=.9).outputs[0]).outputs[0],i3=(1,1,.42)).outputs[0],i2=.55).outputs[0]
c=mix(math_('MULTIPLY',lerp(crack,.0,.022,1,0),lerp(big,.42,.56,0,.9)),c,col('090E12'))
c=mix(math_('MULTIPLY',lerp(z,.1,3.6,1,0),lerp(near,.3,.8,.9,0)),c,col('19C9A4')); c=mix(math_('MULTIPLY',lerp(z,-.6,1.3,.55,0),lerp(fine,.35,.6,.3,1)),c,col('5E5A4E'))
emit=node('Emission',i0=c); out=node('OutputMaterial'); K.new(emit.outputs[0],out.inputs[0])
height=math_('ADD',math_('ADD',math_('MULTIPLY',fine,.35),math_('MULTIPLY',strata,.5)),math_('MULTIPLY',lerp(crack,0,.03,-1,0),.5))
bsdf=node('BsdfPrincipled'); K.new(node('Bump',i0=.6,i1=.22,i3=height).outputs[0],bsdf.inputs['Normal']); target=node('TexImage')
for o in P: o.data.materials.clear(); o.data.materials.append(ma)
sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.device='CPU'; sc.render.bake.margin=6; sc.view_settings.view_transform='Standard'
def bake(name,kind,shader,color):
    im=bpy.data.images.new(name,1024,1024,alpha=False); im.colorspace_settings.name='sRGB' if color else 'Non-Color'; target.image=im; N.active=target; target.select=True
    K.new(shader.outputs[0],out.inputs[0]); bpy.ops.object.bake(type=kind,margin=6); im.filepath_raw=os.path.abspath(f'{OUT}/Slabs-{name}.png'); im.file_format='PNG'; im.save(); return im
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in P]; bpy.context.view_layer.objects.active=P[0]
C=bake('Color','EMIT',emit,True); bake('Normal','NORMAL',bsdf,False)
im=bpy.data.images.new('Roughness',64,64,alpha=False); im.generated_color=(.86,.86,.86,1); im.filepath_raw=os.path.abspath(f'{OUT}/Slabs-Roughness.png'); im.file_format='PNG'; im.scale(1024,1024); im.save()
# --- снимок: как это выглядит с картинкой на свету
show=bpy.data.materials.new('Show'); show.use_nodes=True; n=show.node_tree.nodes; b=next(x for x in n if x.type=='BSDF_PRINCIPLED'); t=n.new('ShaderNodeTexImage'); t.image=C; show.node_tree.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.86
lit=bpy.data.materials.new('Lit'); lit.use_nodes=True; e=lit.node_tree.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=col('3CF0C8'); e.inputs[1].default_value=2.5; lit.node_tree.links.new(e.outputs[0],next(x for x in lit.node_tree.nodes if x.type=='OUTPUT_MATERIAL').inputs[0])
G=[o for o in sc.objects if o.name.startswith('Glow')]
for o in P: o.data.materials[0]=show
for o in G: o.data.materials.append(lit)
back={o: o.location.copy() for o in P+G}
for o in P+G: i=int(o.name[-1]); o.location=((i-1)*8.5-21,0,0) if i<7 else ((i-7)*4-4,-6,1)
s=bpy.data.lights.new('s','SUN'); s.energy=3.2; s.angle=.05; so=bpy.data.objects.new('s',s); so.rotation_euler=(.9,0,-.7); sc.collection.objects.link(so); w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; next(x for x in w.node_tree.nodes if x.type=='BACKGROUND').inputs[0].default_value=(.36,.44,.6,1)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); cam.data.lens=40; cam.location=(0,-58,16); cam.rotation_euler=((Vector((0,0,3.6))-cam.location).to_track_quat('-Z','Y')).to_euler(); sc.collection.objects.link(cam); sc.camera=cam
sc.render.resolution_x,sc.render.resolution_y=1500,560; sc.render.filepath=os.path.abspath(f'{OUT}/Slabs-Show.png'); sc.cycles.samples=24; bpy.ops.render.render(write_still=True)
for o in P+G: o.location=(0,0,0)
for o in (so,cam): bpy.data.objects.remove(o)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(f'{OUT}/Slabs.blend')); print('SLABS',[(o.name,len(o.data.polygons)) for o in P+G])
