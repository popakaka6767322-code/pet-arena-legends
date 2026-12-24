# hq_export.py имя Файл: существо с текстурами для игры. Кости и движения лежат как у всех, сетки и картинки отдельно в Skins/Файл/1, 2, ...
import bpy,sys,os,re,importlib,numpy as np,base64; sys.path.insert(0,os.getcwd()); from PIL import Image
N,OUT=sys.argv[1:3]; ROOT=sys.argv[3]; import codec,zstandard; from codec import enc,pack; from gamekit import *
a=importlib.import_module('anim_'+N); hq=importlib.import_module(N+'2'); names=list(a.BONES); I={n:i for i,n in enumerate(names)}; SC=getattr(hq,'SCALE',1.); GLOW=getattr(hq,'GLOW',('Flames','Eyes'))
bpy.ops.wm.open_mainfile(filepath=N+'_rigged.blend'); im=np.asarray(Image.open(f'tex/{N}2_color.png').convert('RGB'),float)/255; h=im.shape[0]; P=[]
for q in hq.PARTS:
    o=bpy.data.objects[q[0]]; me=o.data; V=np.array([v.co for v in me.vertices]); F=np.array([p.vertices for p in me.polygons]); uv=np.array([l.uv for l in me.uv_layers[0].data]); uv[:,1]=1-uv[:,1]; L=F.ravel()
    c=im[np.clip((uv[:,1]*h).astype(int),0,h-1),np.clip((uv[:,0]*h).astype(int),0,h-1)]; K=np.zeros((len(V),3)); cnt=np.zeros(len(V)); np.add.at(K,L,c); np.add.at(cnt,L,1); K/=np.maximum(cnt,1)[:,None]
    W=np.zeros((len(V),len(names))); g=[I[x.name] for x in o.vertex_groups]
    for i,v in enumerate(me.vertices):
        for e in v.groups: W[i,g[e.group]]=e.weight
    k=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,k,1); w/=w.sum(1,keepdims=True); V=(V@C.T)*SC
    r=np.full(len(V),-1); order=np.unique(L,return_index=True); order=order[0][np.argsort(order[1])]; r[order]=np.arange(len(order))   # точки по порядку треугольников: так лучше сжимается
    P.append(dict(name=q[0],V=V[order],F=r[F],K=K[order],k=k[order],w=w[order],uv=uv,flat=bool(q[7]),glow=q[0] in GLOW))
body=sorted([p for p in P if not p['glow']],key=lambda p:p['flat']); M=[mesh('Body',body)]+[mesh(p['name'],[p]) for p in P if p['glow']]
def clip(act,sec,f):
    n=max(4,round(sec*(16 if act in('Idle','Walk') else 24)))+1; Q=[]; T=[]
    for i in range(n):
        D,mv,*x=f(i/(n-1)); x=x[0] if x else {}; row=[]
        for b in names: p=a.BONES[b][0]; q=np.array(quat(C@((D[p].T if p else np.eye(3))@D[b])@C.T)); row.append(q)
        if Q: row=[q if q@z>=0 else -q for q,z in zip(row,Q[-1])]
        Q.append(row); T.append([C@mv*SC]+[SC*C@(D[a.BONES[b][0]].T@x.get(b,np.zeros(3))) for b in getattr(a,'FALL',())])
    return dict(name=act,seconds=sec,frames=n,data=b64(np.round(np.array(Q)*32767).astype('<i2').tobytes(),np.round(np.array(T)*2000).astype('<i2').tobytes()))
CL=[clip(k,*v) for k,v in a.ANIMS.items()]
H=np.array([a.BONES[n][1] for n in names])@C.T*SC; S=shapes(P,H); V=np.concatenate([p['V'] for p in P]); B=[[n,I.get(a.BONES[n][0],-1)+1]+[round(float(x),4) for x in h_-(H[I[a.BONES[n][0]]] if a.BONES[n][0] else 0)] for n,h_ in zip(names,H)]
# картинки: цвет 1024, рельеф 512, свечение, блеск и металл 256
rs=lambda k,z,m='RGB': np.asarray(Image.open(f'tex/{N}2_{k}.png').convert(m).resize((z,z),Image.BOX),float); QC,QH,QN,QM=2,4.5,2.6,2.5   # такие же шаги стоят в Skin.luau
c=rs('color',1024); y=c@[.299,.587,.114]; n_=rs('normal',512); mk=[rs(k,256,'L') for k in ('glow','rough','metal')]; metal=mk[2].max()>40
raw=pack([enc(x,QM) for x in (mk if metal else mk[:2])]+[enc(n_[...,0],QN),enc(n_[...,1],QN),enc(y,QC),enc(128+(c[...,2]-y)*.564,QH),enc(128+(c[...,0]-y)*.713,QH)])
skin=[p for p in P if not p['glow']]; middle=float(np.mean(np.concatenate([p['K'] for p in skin])@[.3,.59,.11]))   # обычная яркость шкуры: от неё считается окрас из магазина
sizes=[len(m['data']) for m in M]; t='|'.join([m.pop('data') for m in M]+[base64.b64encode(raw).decode()])   # сетки по порядку, последними картинки
D=f'{ROOT}/../skins/{OUT}'; os.makedirs(D,exist_ok=True); [os.remove(f'{D}/{f}') for f in os.listdir(D)]; LINE='-- Собрано models/src/hq_export.py, руками не менять.'
for i in range(0,len(t),190000): open(f'{D}/{i//190000+1}.luau','w').write(f'{LINE}\nreturn "{t[i:i+190000]}"\n')
out=[LINE,'return {',f'\theight = {V[:,1].max():.2f}, front = {-V[:,2].min():.2f},',f'\twalk = {a.SPEED["Walk"]*SC:.2f}, run = {a.SPEED["Run"]*SC:.2f},',f'\tskin = {{ metal = {lua(bool(metal))}, middle = {middle:.3f} }},','\t-- имя, номер родителя, сдвиг от него','\tbones = {']+['\t\t'+lua(b)+',' for b in B]+['\t},','\tmoving = '+lua([I[b]+1 for b in getattr(a,'FALL',())])+',','\tmeshes = {']+['\t\t'+lua(m)+',' for m in M]+['\t},','\t-- кость, светится, угловатая, цвет, место, поворот, размер','\tshapes = {']+['\t\t'+lua(x)+',' for x in S]+['\t},','}','']
f=f'{ROOT}/Creatures/{OUT}.luau'; mv=f'{ROOT}/Moves/{OUT}.luau'; open(f,'w').write('\n'.join(out)); open(mv,'w').write('\n'.join([out[0],'return {']+[f'\t{x.pop("name")} = '+lua(x)+',' for x in CL]+['}','']))
print('GAME',N,'треугольников',[m['tris'] for m in M],'вершин',[m['verts'] for m in M],'точек развёртки',[m['corners'] for m in M],'байт',os.path.getsize(f),os.path.getsize(mv),'сетки',sizes,'всего',len(t)); assert max(os.path.getsize(f),os.path.getsize(mv))<199000
