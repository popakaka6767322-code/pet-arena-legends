# blender -b --factory-startup -P src/fx/meteor.py -- ../src/shared/Props [снимок.png] : камень с неба и воронка от него (FxMeteor, FxScorch).
# Оба сложены из угловатых глыб с зазорами, в зазорах видна раскалённая сердцевина. Body: глыбы, оттенки белого, цвет ставит эффект. Glow: сердцевина.
# Размер камня и воронки: радиус 1.
import bpy,sys,base64,numpy as np
OUT,*SHOT=sys.argv[sys.argv.index('--')+1:]; rng=np.random.default_rng(11); unit=lambda v: v/np.linalg.norm(v,axis=-1,keepdims=True)
def cell(i,S,lines):   # многоугольник вокруг точки: от большого квадрата отрезаем всё, что ближе к соседям
    P=[np.array(q,float) for q in ((-9,-9),(9,-9),(9,9),(-9,9))]
    for n,d in lines:   # оставляем n·p<=d
        Q=[]
        for a,b in zip(P,P[1:]+P[:1]):
            x,y=n@a-d,n@b-d
            if x<=0: Q.append(a)
            if x*y<0: Q.append(a+(b-a)*x/(x-y))
        P=Q
        if len(P)<3: return None
    keep=[p for p,q in zip(P,P[1:]+P[:1]) if np.linalg.norm(p-q)>.02]; return np.array(keep) if len(keep)>2 else None
class Mesh:
    def __init__(s): s.P=[];s.T=[];s.C=[]
    def add(s,P,T,C): n=len(s.P); s.P+=list(P); s.T+=[tuple(q+n for q in t) for t in T]; s.C+=list(C)
def block(M,rings,shade,top):   # глыба из колец сечения снизу вверх и вершины
    n=len(rings[0]); P=np.concatenate(rings+[top[None]]); T=[]
    for r in range(len(rings)-1):
        for k in range(n): a,b=r*n+k,r*n+(k+1)%n; T+=[(a,b,b+n),(a,b+n,a+n)] if (k+r)%2 else [(a,b,a+n),(b,b+n,a+n)]
    o=(len(rings)-1)*n; T+=[(o+k,o+(k+1)%n,o+n) for k in range(n)]; M.add(P,T,np.concatenate([np.full(n,s) for s in shade]+[[shade[-1]*1.04]]))
def waves(k,a):   # гладкая неровность по направлению
    W=rng.standard_normal((6,3))*k; F=rng.uniform(0,6.3,6); return lambda d: a*np.sin(d@W.T+F).mean(-1)*2.2
# Камень: кусок скалы, а не мяч
body,glow=Mesh(),Mesh(); big,mid=waves(1.5,.24),waves(4.2,.07); form=lambda d: (1+big(d)+mid(d))[...,None]*d*np.array([.95,1.05,.9])
S=[unit(rng.standard_normal(3))]
while len(S)<74:   # глыбы разной величины: местами густо, местами редко
    q=unit(rng.standard_normal(3)); near=min(np.arccos(np.clip(q@s,-1,1)) for s in S)
    if near>.26+.16*np.sin(q@[3.1,1.7,-2.3]+1): S.append(q)
    elif rng.random()<.0006: break
S=np.array(S)
for i,s in enumerate(S):
    e1=unit(np.cross(s,[.3,.9,.2])); e2=np.cross(s,e1); lines=[(np.array([(t-s)@e1,(t-s)@e2]),(s-t)@s) for j,t in enumerate(S) if j!=i and t@s>.1]; C=cell(i,S,lines)
    if C is None: continue
    mid_=C.mean(0); gap=rng.uniform(.70,.90); high=rng.uniform(.0,.16)+(.14 if rng.random()<.16 else 0); tilt=rng.normal(0,.17,2); ring=[]
    for k,(shrink,up) in enumerate(((gap*1.02,-.16),(gap,.0),(gap*rng.uniform(.62,.82),.055))):
        c=mid_+(C-mid_)*shrink*(1+rng.uniform(-.06,.06,(len(C),1))*(k>0)); d=unit(s+c@np.stack([e1,e2])); lift=up+high*(k>0)+(c-mid_)@tilt*(k>0); ring.append(form(d)*(1+lift)[:,None])
    d=unit(s+(mid_+rng.normal(0,.04,2))@np.stack([e1,e2])); tone=rng.uniform(.62,1); block(body,ring,[tone*.34,tone*.72,tone],form(d)*(1+.07+high))
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3,radius=1); me=bpy.context.object.data; d=unit(np.array([v.co for v in me.vertices])); glow.add(form(d)*.935,[tuple(p.vertices) for p in me.polygons],np.ones(len(d)))
# Воронка: в середине плиты просели и плавают в лаве, по краю вздыбились
pit,lava=Mesh(),Mesh(); R=[]
while len(R)<120:
    a,r=rng.uniform(0,6.283),rng.random()**.62; q=np.array([np.cos(a),np.sin(a)])*r
    if all(np.linalg.norm(q-t)>.075+.07*t_ for t,t_ in ((t,np.linalg.norm(t)) for t in R)): R.append(q)
    elif rng.random()<.0015: break
rim=waves(2.2,.10)
for i,s in enumerate(R):
    lines=[(t-s,((t@t)-(s@s))/2-(t-s)@s) for j,t in enumerate(R) if j!=i]+[(np.array([np.cos(a),np.sin(a)]),1.0-s@[np.cos(a),np.sin(a)]) for a in np.arange(0,6.28,.35)]; C=cell(i,R,lines)
    if C is None: continue
    r=np.linalg.norm(s); out=s/max(r,1e-3); edge=.80+rim(np.array([*out,0.]))
    if r>edge+.05 and rng.random()<.25+(r-edge-.05)*4: continue
    mid_=C.mean(0); gap=.56+.34*min(1,r/.75)+rng.uniform(-.05,.03); wall=np.exp(-((r-edge+.08)/(.10 if r>edge-.08 else .15))**2); high=.015+.055*rng.random()+wall*rng.choice([.07,.12,.17,.30],p=[.3,.35,.25,.1]); slope=-out*wall*rng.uniform(.3,1.0)*(1 if r<edge else 1.6)+rng.normal(0,.10,2); ring=[]
    for k,shrink in enumerate((gap*1.04,gap,gap*rng.uniform(.66,.86))):
        c=mid_+(C-mid_)*shrink*(1+.10*np.sin(np.arange(len(C))*2.3+i))[:,None]*(.86 if r>edge+.02 else 1); y=np.array([-.10,.0,.022])[k]+(high+(c-mid_)@slope if k else 0)*np.ones(len(c)); p=s+c; ring.append(np.c_[p[:,0],np.maximum(y,-.10),p[:,1]])
    tone=rng.uniform(.55,1)*(.55+.45*min(1,r/.7)); p=s+mid_; block(pit,ring,[tone*.3,tone*.7,tone],np.array([p[0],high+.03,p[1]]))
ang=np.linspace(0,2*np.pi,40,endpoint=False); wide=.80+.07*np.sin(ang*3+1)+.05*np.sin(ang*7); L=[np.array([0,.028,0.])]+[np.array([np.cos(a)*w*f,h,np.sin(a)*w*f]) for f,h in ((.5,.022),(1,-.02)) for a,w in zip(ang,wide)]
lava.add(L,[(0,1+(k+1)%40,1+k) for k in range(40)]+[t for k in range(40) for t in ((1+k,1+(k+1)%40,41+k),(1+(k+1)%40,41+(k+1)%40,41+k))],np.ones(len(L)))
def face(M,heart):   # грани наружу
    P,T=np.array(M.P),np.array(M.T); c=P[T]; n=np.cross(c[:,1]-c[:,0],c[:,2]-c[:,0]); way=heart(c.mean(1)); bad=(n*way).sum(1)<0; T[bad]=T[bad][:,::-1]; M.P,M.T,M.C=P,T,np.array(M.C)
for M in (body,glow): face(M,lambda m: m)
def hubs(M): # у плиты наружу значит от её середины
    P,T=np.array(M.P),np.array(M.T); lab=np.arange(len(P))
    for _ in range(9): np.minimum.at(lab,T.ravel(),np.repeat(lab[T].min(1),3))
    mid={l: P[lab==l].mean(0) for l in np.unique(lab)}; face(M,lambda m: m-np.array([mid[l] for l in lab[T[:,0]]]))
hubs(pit); face(lava,lambda m: np.tile([0,1.,0],(len(m),1)))
b64=lambda b: base64.b64encode(b).decode(); f=lambda x: '{ '+', '.join('%.3f'%q for q in x)+' }'
def write(name,parts):
    L=[]
    for n,M,g in parts:
        v=M.P; c=(v.min(0)+v.max(0))/2; N=len(v); k=np.repeat(np.round(np.clip(M.C,0,1)*255).astype('u1'),3).reshape(-1,3); col='%02X%02X%02X'%tuple(k.mean(0).astype(int))
        data=b64(np.round((v-c)*2000).astype('<i2').tobytes()+k.tobytes()+bytes(N*4)+bytes([255,0,0,0])*N+M.T.ravel().astype('<u2').tobytes()); L.append(f'\t\t{{ name = "{n}", glow = {"true" if g else "false"}, color = "{col}", center = {f(c)}, size = {f(np.ptp(v,0))}, verts = {N}, tris = {len(M.T)}, flat = 0, data = "{data}" }},'); print('MESH',name,n,'треуг.',len(M.T),'размер',np.ptp(v,0).round(2))
    top=max(M.P[:,1].max() for _,M,_ in parts)
    open(f'{OUT}/{name}.luau','w',encoding='utf-8',newline='\r\n').write('\n'.join(['-- Собрано models/src/fx/meteor.py, руками не менять.','return {',f'\theight = {top:.2f},','\tbones = { { "Root", 0, 0, 0, 0 } },','\tmoving = {},','\tmeshes = {',*L,'\t},','\tshapes = {','\t\t{ 0, true, false, "FFFFFF", 0, 0, 0, 0, 0, 0, 1, 1.6, 1.6, 1.6 },','\t},','}','']))
write('FxMeteor',(('Body',body,False),('Glow',glow,True))); write('FxScorch',(('Body',pit,False),('Glow',lava,True)))
if SHOT:
    sc=bpy.context.scene; [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]
    for M,g,at in ((body,0,(-1.3,0,0)),(glow,1,(-1.3,0,0)),(pit,0,(1.4,0,-.5)),(lava,1,(1.4,0,-.5))):
        m=bpy.data.meshes.new('v'); m.from_pydata((M.P@np.array([[1,0,0],[0,0,1],[0,-1,0.]])).tolist(),[],M.T.tolist()); a=m.color_attributes.new('Col','FLOAT_COLOR','POINT'); q=np.ones((len(M.P),4)); q[:,:3]=[1,.35,.05] if g else M.C[:,None]*[.34,.25,.22]; a.data.foreach_set('color',q.ravel()); o=bpy.data.objects.new('v',m); o.location=at; sc.collection.objects.link(o)
    cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=5.4; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); co.location=(0,-8,5); co.rotation_euler=(1.01,0,0); sc.camera=co
    sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.color_type='VERTEX'; sc.display.shading.light='STUDIO'; sc.render.resolution_x,sc.render.resolution_y=1400,760; sc.render.filepath=SHOT[0]; bpy.ops.render.render(write_still=True)
