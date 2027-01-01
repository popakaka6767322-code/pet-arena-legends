# blender -b файл.blend -P src/ai/spirit.py -- Имя ../src/shared/Props/FxИмя.luau : голова существа на длинной шее, отдельной гранёной деталью: из неё эффекты лепят дух зверя.
# Ноль детали в кости головы, морда к -Z. Body: сама голова, оттенки белого, цвет ставит эффект. Glow: рога, зубы, глаза и светящиеся жилы.
import bpy,sys,base64,math,numpy as np; from mathutils import Matrix,Vector
NAME,OUT=sys.argv[sys.argv.index('--')+1:][:2]; C=np.array([[-1,0,0],[0,0,1],[0,1,0.]]); TRIS,GAPE=1900,12
rig=next(o for o in bpy.data.objects if o.type=='ARMATURE'); ob=next(o for o in bpy.data.objects if o.type=='MESH' and o.parent==rig); me=ob.data; G={g.index:g.name for g in ob.vertex_groups}; nv=len(me.vertices)
w={n:np.zeros(nv) for n in('Head','Jaw','Neck')}
for v in me.vertices:
    for g in v.groups:
        if G[g.group] in w: w[G[g.group]][v.index]=g.weight
home=np.array(rig.data.bones['Head'].head_local); hinge=np.array(rig.data.bones['Jaw'].head_local); V=np.array([v.co for v in me.vertices]); keep=w['Head']+w['Jaw']+w['Neck']*(V[:,1]<home[1]+.35)>.5
a=math.radians(GAPE); R=np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]); X=V+w['Jaw'][:,None]*((V-hinge)@R.T-(V-hinge))-home   # пасть раскрыта
F=np.array([p.vertices for p in me.polygons]); uv=np.zeros(len(me.loops)*2); me.uv_layers.active.data.foreach_get('uv',uv); uv=uv.reshape(-1,3,2).mean(1); ok=keep[F].all(1)
def look(word):
    im=next(i for i in bpy.data.images if word in i.name); px=np.array(im.pixels[:],dtype=float).reshape(im.size[1],im.size[0],-1)[:,:,:3]; return px[np.clip((uv[:,1]*im.size[1]).astype(int),0,im.size[1]-1),np.clip((uv[:,0]*im.size[0]).astype(int),0,im.size[0]-1)]
lit,tone=look('свечение').max(1),look('цвет'); pale=tone.min(1)   # жилы светятся, зубы и рога светлые во всех цветах
use=np.unique(F[ok]); at=np.full(nv,-1); at[use]=np.arange(len(use)); m=bpy.data.meshes.new('h'); m.from_pydata(X[use].tolist(),[],at[F[ok]].tolist()); o=bpy.data.objects.new('h',m); bpy.context.scene.collection.objects.link(o)
vl=bpy.context.view_layer; vl.objects.active=o; d=o.modifiers.new('d','DECIMATE'); d.ratio=min(1,TRIS/ok.sum()); d.use_collapse_triangulate=True; m=bpy.data.meshes.new_from_object(o.evaluated_get(vl.depsgraph) if vl.update() is None else o)
P=np.array([v.co for v in m.vertices]); T=np.array([p.vertices for p in m.polygons]); mid=P[T].mean(1); n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
old=X[F[ok]].mean(1); near=np.array([((old-q)**2).sum(1).argmin() for q in mid]); lit,pale=lit[ok][near],pale[ok][near]
E_=np.concatenate([T[:,:2],T[:,1:],T[:,::2]]); E_=np.unique(np.sort(E_,1),axis=0); deg=np.bincount(E_.ravel(),minlength=len(P))[:,None]; soft=P.copy()
for _ in range(14): q=np.zeros_like(P); np.add.at(q,E_[:,0],soft[E_[:,1]]); np.add.at(q,E_[:,1],soft[E_[:,0]]); soft+=.5*(q/np.maximum(deg,1)-soft)
far=np.linalg.norm(P-soft,axis=1)[T].max(1); hot=(lit>.45)|(far>np.percentile(far,88))|((pale>.5)&(mid[:,1]<-.9))
# шея: гранёная труба по плавной дуге назад и вниз, ноль её в затылке, вдоль хребта шипы
rnd=np.random.default_rng(7); RINGS,SIDES=13,9; s=np.linspace(0,1,RINGS)[:,None]; K=np.array([[0,-.15,-.12],[0,1.35,.55],[0,1.75,-1.7],[0,.75,-3.9]]); line=(1-s)**3*K[0]+3*(1-s)**2*s*K[1]+3*(1-s)*s*s*K[2]+s**3*K[3]; run=np.gradient(line,axis=0); run/=np.linalg.norm(run,axis=1,keepdims=True); back=np.cross(run,[1,0,0]); back*=np.sign((back*[0,.6,1]).sum(1))[:,None]
NP,NT,NH=[],[],[]
for i in range(RINGS):
    r=.5+.42*i/(RINGS-1)
    for j in range(SIDES): b=2*math.pi*(j+.5*(i%2))/SIDES; q=r*rnd.uniform(.9,1.1); NP.append(line[i]+np.array([1,0,0])*math.cos(b)*q*.88+back[i]*math.sin(b)*q*1.1)
for i in range(RINGS-1):
    for j in range(SIDES):
        a0,a1=i*SIDES+j,i*SIDES+(j+1)%SIDES; b0,b1=a0+SIDES,a1+SIDES
        NT+=[(a0,b0,a1),(a1,b0,b1)] if i%2 else [(a0,b0,b1),(a0,b1,a1)]
NH=[False]*len(NT)
for i in range(1,RINGS-1):   # шипы: посередине большие, по бокам малые
    for x,long,lay in((0,1.05,0),(-.62,.5,.55),(.62,.5,.55)):
        r=.5+.42*i/(RINGS-1); foot=line[i]+back[i]*r*(1.0-.45*abs(x))+np.array([x*r*1.1,0,0]); out=back[i]*(1-lay)+np.array([np.sign(x)*lay,0,0]); q=len(NP); wide=.2 if x==0 else .13
        NP+=[foot-run[i]*wide*1.6,foot+run[i]*wide*1.6,foot+np.array([wide*.6,0,0]),foot-np.array([wide*.6,0,0]),foot+(out+run[i]*.75)*long*(.55+.5*math.sin(math.pi*i/(RINGS-1)))]
        NT+=[(q,q+2,q+4),(q+2,q+1,q+4),(q+1,q+3,q+4),(q+3,q,q+4)]; NH+=[True]*4
NP,NT=np.array(NP),np.array(NT); c=NP[NT]; fn=np.cross(c[:,1]-c[:,0],c[:,2]-c[:,0]); hub=np.array([line[((line-q)**2).sum(1).argmin()] for q in c.mean(1)])
for f in range(len(NT)):   # грани наружу
    heart=hub[f] if not NH[f] else NP[SIDES*RINGS+(NT[f].min()-SIDES*RINGS)//5*5:][:4].mean(0)
    if fn[f]@(c[f].mean(0)-heart)<0: NT[f]=NT[f][::-1]
T=np.concatenate([T,NT+len(P)]); P=np.concatenate([P,NP]); hot=np.concatenate([hot,NH]); mid=P[T].mean(1); n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
shade=np.clip(.7+.24*n[:,2]-.1*n[:,1]+.2*np.clip(-mid[:,1]/2,0,1)+.09*n[:,0]-.1*np.clip(-mid[:,2]/4,0,1),.35,1)   # сверху и к морде светлее
def mesh(name,glow,pick):   # у каждой грани свои три точки: так у неё свой оттенок
    t=T[pick]; v=P[t].reshape(-1,3)@C.T; c=(v.min(0)+v.max(0))/2; k=np.repeat(np.round(shade[pick]*255).astype('u1'),9).reshape(-1,3); N=len(v); col='%02X%02X%02X'%tuple(k.mean(0).astype(int))
    data=base64.b64encode(np.round((v-c)*2000).astype('<i2').tobytes()+k.tobytes()+bytes(N*4)+bytes([255,0,0,0])*N+np.arange(N).astype('<u2').tobytes()).decode(); f=lambda x: '{ '+', '.join('%.3f'%q for q in x)+' }'
    return f'\t\t{{ name = "{name}", glow = {"true" if glow else "false"}, color = "{col}", center = {f(c)}, size = {f(np.ptp(v,0))}, verts = {N}, tris = {len(t)}, flat = 0, data = "{data}" }},'
top=(P@C.T)[:,1].max(); print('HEAD',len(T),'граней, светится',hot.sum(),'размер',np.ptp(P,0).round(2))
open(OUT,'w',encoding='utf-8',newline='\r\n').write('\n'.join(['-- Собрано models/src/ai/spirit.py, руками не менять.','return {',f'\theight = {top:.2f},','\tbones = { { "Root", 0, 0, 0, 0 } },','\tmoving = {},','\tmeshes = {',mesh('Body',False,~hot),mesh('Glow',True,hot),'\t},','\tshapes = {','\t\t{ 0, true, false, "FFFFFF", 0, 0, -0.9, 0, 0, 0, 1, 1.2, 1.2, 2 },','\t},','}','']))
if len(sys.argv)>sys.argv.index('--')+3:   # снимок для просмотра: сзади сверху, сбоку, спереди
    sc=bpy.context.scene; [o_.hide_set(True) or setattr(o_,'hide_render',True) for o_ in bpy.data.objects]; cols={}
    for s,(y,pitch) in enumerate(((180,25),(65,15),(0,10))):
        m2=bpy.data.meshes.new('v'); m2.from_pydata(P.tolist(),[],T.tolist()); at_=m2.color_attributes.new('Col','FLOAT_COLOR','CORNER'); at_.data.foreach_set('color',np.repeat(np.where(hot[:,None],[[1,1,1,1]],np.c_[shade*.15,shade*.6,shade*.8,np.ones(len(T))]),3,0).ravel()); q=bpy.data.objects.new('v',m2); sc.collection.objects.link(q); q.rotation_euler=(math.radians(pitch),0,0); q.matrix_world=Matrix.Translation((s*4.4,0,1.2))@Matrix.Rotation(math.radians(pitch),4,'X')@Matrix.Rotation(math.radians(y),4,'Z')
    cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=14; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); co.location=(4.4,12,0); co.rotation_euler=(math.pi/2,0,math.pi); sc.camera=co
    sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.color_type='VERTEX'; sc.display.shading.light='STUDIO'; sc.display.shading.show_backface_culling=True; sc.render.resolution_x,sc.render.resolution_y=1500,600; sc.render.image_settings.file_format='JPEG'; sc.render.filepath=sys.argv[sys.argv.index('--')+3]; bpy.ops.render.render(write_still=True)
