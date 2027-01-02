# Модель локации из Blender (их делает ChatGPT) -> предмет карты в том же виде, в каком hq/prop_skin.py делает остальные.
# blender -b --factory-startup Модель.blend -P location.py -- Имя папка_src папка_с_картинками Начало [сторона [яркость насыщенность [объект [зерно]]]]
# Если в файле несколько моделей, словом «объект» назовите нужную: возьмём только её и поставим в середину.
# Зерно: крупная модель вблизи мыльная, крапинки камня это прячут. Скалам вепря дано 0.035.
# Свет в игре делает красное и оранжевое ярче, чем в Blender: для таких моделей яркость 0.6, насыщенность 0.8.
# Картинки: Начало-Color.png, Начало-Normal.png, Начало-Roughness.png. Файл Blender только читаем. Нужны лишь numpy и zstandard: они есть в самом Blender.
# Объекты, в имени которых есть Glow или Flame, становятся отдельной светящейся сеткой: её цвет меняет игра. Piece…: у каждого своя сетка, картинка общая (так сделаны FxSlabs).
import bpy,sys,os,base64,numpy as np,zstandard
N,SRC,PICS,PRE,*more=sys.argv[sys.argv.index('--')+1:]; Z=int(more[0]) if more else 1024; SHADE,RICH=[float(v) for v in more[1:3]] if len(more)>2 else (1,1)
if len(more)>3:
    one=bpy.data.objects[more[3]]; one.location.x=one.location.y=0; [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o is not one]; bpy.context.view_layer.update()
C=np.array([[-1,0,0],[0,0,1],[0,1,0.]])   # Blender: верх Z, Roblox: верх Y
LINE='-- Собрано models/src/world/location.py, руками не менять.'; rng=np.random.default_rng(1)
b64=lambda b: base64.b64encode(b).decode(); zst=lambda b: zstandard.ZstdCompressor(level=22).compress(b)
def image(k):   # строки сверху вниз, значения 0..255
    im=bpy.data.images.load(os.path.abspath(f'{PICS}/{PRE}-{k}.png')); im.colorspace_settings.name='Non-Color'; w,h=im.size; a=np.empty(w*h*4,'f4'); im.pixels.foreach_get(a); return a.reshape(h,w,4)[::-1,:,:3].astype(float)*255
def small(x,z): k=x.shape[0]//z; return x[:z*k,:z*k].reshape(z,k,z,k,-1).mean((1,3))
# То же сжатие, что в hq/codec.py
ZZ=[(d-t,t) if d%2 else (t,d-t) for d in range(15) for t in range(max(0,d-7),min(7,d)+1)]; ZZ=[r*8+c for r,c in ZZ]
DCT=np.array([[(np.sqrt(1/8) if f==0 else .5)*np.cos((2*p+1)*f*np.pi/16) for p in range(8)] for f in range(8)])
STEP=np.array([[1+.28*(u+v)+.045*(u*u+v*v) for u in range(8)] for v in range(8)]); STEP[0,0]=.5
def enc(x,q):
    h,w=x.shape; b=(x-128).reshape(h//8,8,w//8,8).transpose(0,2,1,3).reshape(-1,8,8); k=DCT@b@DCT.T/8/(STEP*q)
    k=np.sign(k)*np.floor(np.abs(k)+np.where(np.arange(64).reshape(8,8)>0,.356,.5)); k=np.clip(k,-127,127).reshape(-1,64)[:,ZZ]; n=np.where(k.any(1),64-np.argmax(k[:,::-1]!=0,1),0)
    return n.astype('u1').tobytes()+b''.join(k[:,i].astype('i1').tobytes() for i in range(n.max()))
color=small(image('Color'),Z); grey=(color@[.299,.587,.114])[...,None]; color=np.clip((grey+(color-grey)*RICH)*SHADE,0,255); normal=small(image('Normal'),Z//2); rough=small(image('Roughness'),Z//4)[...,0]
if len(more)>4:
    def speck(k):   # пятнышки размером около k точек, разброс 1
        a=rng.normal(size=(Z,Z))
        for ax in (0,1,0,1): a=sum(np.roll(a,i,ax) for i in range(k))
        return (a/a.std())[...,None]
    color=np.clip(color*(1+float(more[4])*(.55*speck(2)+.6*speck(4)+.5*speck(9))),0,255)
y=color@[.299,.587,.114]; raw=enc(np.zeros_like(rough),2.5)+enc(rough,2.5)+enc(normal[...,0],2.6)+enc(normal[...,1],2.6)+enc(y,2)+enc(128+(color[...,2]-y)*.564,4.5)+enc(128+(color[...,0]-y)*.713,4.5)
def read(o):    # сперва гладкие треугольники, потом гранёные
    m=o.data; m.calc_loop_triangles(); M=np.array(o.matrix_world); V=np.array([v.co for v in m.vertices]); V=(V@M[:3,:3].T+M[:3,3])@C.T; t=sorted(m.loop_triangles,key=lambda t: not t.use_smooth); F=np.array([t_.vertices for t_ in t]); L=np.array([t_.loops for t_ in t])
    uv=np.array([l.uv for l in m.uv_layers[0].data]) if m.uv_layers else np.zeros((len(m.loops),2)); uv=uv[L.ravel()]; uv[:,1]=1-uv[:,1]; return V,F,uv,sum(t_.use_smooth for t_ in t)
planes=lambda x: (x:=np.asarray(x)&65535,(x&255).astype('u1').T.tobytes()+(x>>8).astype('u1').T.tobytes())[1]
step=lambda x: np.diff(np.asarray(x).astype(int),axis=0,prepend=0); new=lambda x: np.maximum.accumulate(np.r_[-1,x])[:-1]+1-x
def first(ix,n):  # номера по порядку первого появления
    u,at=np.unique(ix,return_index=True); u=u[np.argsort(at)]; r=np.full(n,-1); r[u]=np.arange(len(u)); return u,r[ix]
def mesh(name,parts,glow):
    V=[];F=[];U=[]; b=0
    for smooth in (True,False):   # гладкие всех частей впереди
        b=0
        for v,f,uv,s in parts: cut=slice(0,s) if smooth else slice(s,None); F.append(f[cut]+b); U.append(uv.reshape(-1,3,2)[cut]); b+=len(v)
    V=np.concatenate([p[0] for p in parts]); F=np.concatenate(F); U=np.concatenate(U).reshape(-1,2); flat=int(sum(p[3] for p in parts))
    u,f=first(F.ravel(),len(V)); V=V[u]; c=(V.min(0)+V.max(0))/2; assert np.abs(V-c).max()<65 and len(V)<65536
    q,ix=np.unique(np.round(np.clip(U,0,1)*4096).astype(int),axis=0,return_inverse=True); u,ix=first(ix.ravel(),len(q)); q=q[u]; n=len(V); w=np.zeros((n,4),'u1'); w[:,0]=16
    data=zst(planes(step(np.round((V-c)*500)))+planes(step(q))+planes(new(f)[:,None])+planes(new(ix)[:,None])+np.zeros((n,4),'u1').T.tobytes()+w.T.tobytes())
    at=color[np.clip((U[:,1]*Z).astype(int),0,Z-1),np.clip((U[:,0]*Z).astype(int),0,Z-1)]
    return dict(name=name,glow=glow,color='%02X%02X%02X'%tuple(int(v) for v in at.mean(0)),center=[round(float(v),4) for v in c],size=[round(float(v),4) for v in np.ptp(V,0)],verts=n,tris=len(F),flat=flat,corners=len(q)),b64(data),V,f.reshape(-1,3),at.reshape(-1,3,3).mean(1)
def shapes(V,F,K,n=12):   # силуэт на время загрузки: шары по скоплениям граней
    c=V[F]; ar=np.linalg.norm(np.cross(c[:,1]-c[:,0],c[:,2]-c[:,0]),axis=1); i=rng.choice(len(F),900,p=ar/ar.sum()); X=c[i].mean(1); m=X[rng.choice(900,n,replace=False)]
    for _ in range(20): l=((X[:,None]-m)**2).sum(2).argmin(1); m=np.array([X[l==j].mean(0) if (l==j).any() else m[j] for j in range(n)])
    return [[0,False,False,'%02X%02X%02X'%tuple(int(v) for v in K[i][l==j].mean(0))]+[round(float(v),3) for v in (*((X[l==j].min(0)+X[l==j].max(0))/2),0,0,0,1,*np.maximum(np.ptp(X[l==j],0),.3))] for j in range(n) if (l==j).sum()>3]
def lua(x):
    if isinstance(x,bool): return 'true' if x else 'false'
    if isinstance(x,str): return '"'+x+'"'
    if isinstance(x,dict): return '{ '+', '.join(f'{k} = {lua(v)}' for k,v in x.items())+' }'
    return repr(x) if isinstance(x,(int,float)) else '{ '+', '.join(lua(v) for v in x)+' }'
O=[o for o in bpy.data.objects if o.type=='MESH']; lit=lambda o: 'Glow' in o.name or 'Flame' in o.name; O.sort(key=lambda o: o.name); piece=[o for o in O if o.name.startswith('Piece')]; rest=[read(o) for o in O if not lit(o) and o not in piece]
L=([mesh('Body',rest,False)] if rest else [])+[mesh('Body',[read(o)],False) for o in piece]; body=L[0]; L+=[mesh('Glow',[read(o)],True) for o in O if lit(o)]
text='|'.join([m[1] for m in L]+[b64(zst(raw))]); D=f'{SRC}/skins/{N}'; os.makedirs(D,exist_ok=True); [os.remove(f'{D}/{f}') for f in os.listdir(D)]; put=lambda p,s: open(p,'w',encoding='utf-8',newline='\n').write(s)
for i in range(0,len(text),190000): put(f'{D}/{i//190000+1}.luau',f'{LINE}\nreturn "{text[i:i+190000]}"\n')
V=body[2]; middle=float(color.mean()/255)
put(f'{SRC}/shared/Props/{N}.luau','\n'.join([LINE,'return {',f'\theight = {V[:,1].max():.2f},',f'\tskin = {{ metal = false, middle = {middle:.3f}, side = {Z}, snow = false }},','\tbones = { { "Root", 0, 0, 0, 0 } },','\tmoving = {},','\tmeshes = {']+['\t\t'+lua(m[0])+',' for m in L]+['\t},','\tshapes = {']+['\t\t'+lua(s)+',' for s in shapes(V,body[3],body[4])]+['\t},','}','']))
print('PROP',N,'треуг.',[m[0]['tris'] for m in L],'точек',[m[0]['verts'] for m in L],'размер',np.ptp(V,0).round(1),'от',V.min(0).round(1),'КБ',len(text)//1000)
