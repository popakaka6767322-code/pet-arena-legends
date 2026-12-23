# game_export.py имя Файл треугольники: модель для игры в виде Luau-модуля. Цвет хранится в вершинах, движения в виде поворотов костей.
# Если Roblox не даст собрать сетку, игра покажет запасную фигуру из шаров и блоков: она лежит в том же модуле.
import bpy,sys,os,importlib,numpy as np
sys.path.insert(0,os.getcwd()); from PIL import Image
N,OUT,TRIS=sys.argv[1],sys.argv[2],int(sys.argv[3]); s=importlib.import_module(N); a=importlib.import_module('anim_'+N); from gamekit import *
names=list(a.BONES); I={n:i for i,n in enumerate(names)}
bpy.ops.wm.open_mainfile(filepath=N+'_rigged.blend'); INFO={q[0]:q for q in s.PARTS}; total=sum(len(bpy.data.objects[n].data.polygons) for n in INFO)
SC=getattr(s,'SCALE',1.); P=[]
for n,q in INFO.items():
    o=bpy.data.objects[n]; bpy.context.view_layer.objects.active=o; o.modifiers.clear(); t=len(o.data.polygons); want=max(min(t,160),t*TRIS/total)
    m=o.modifiers.new('d','DECIMATE'); m.ratio=min(1,want/t); m.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d'); me=o.data; me.calc_loop_triangles()
    im=Image.open(f'tex/{N}_{n}.png').convert('RGB'); k=max(1,im.size[0]//512); im=np.asarray(im.reduce(k),float)/255; h=im.shape[0]
    V=np.array([v.co for v in me.vertices]); F=np.array([l.vertices for l in me.loop_triangles]); uv=np.array([l.uv for l in me.uv_layers[0].data]); L=np.array([l.vertex_index for l in me.loops])
    c=im[np.clip(((1-uv[:,1])*h).astype(int),0,h-1),np.clip((uv[:,0]*h).astype(int),0,h-1)]; K=np.zeros((len(V),3)); cnt=np.zeros(len(V)); np.add.at(K,L,c); np.add.at(cnt,L,1); K/=np.maximum(cnt,1)[:,None]
    W=np.zeros((len(V),len(names))); g=[I[x.name] for x in o.vertex_groups]
    for i,v in enumerate(me.vertices):
        for e in v.groups: W[i,g[e.group]]=e.weight
    k=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,k,1); w/=w.sum(1,keepdims=True); used=np.zeros(len(V),bool); used[F]=True; r=np.cumsum(used)-1
    P.append(dict(name=n,V=(V@C.T)[used]*SC,F=r[F],K=K[used],k=k[used],w=w[used],flat=bool(q[6]),glow=q[10]>=.8))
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
H=np.array([a.BONES[n][1] for n in names])@C.T*SC; S=shapes(P,H)
V=np.concatenate([p['V'] for p in P]); B=[[n,I.get(a.BONES[n][0],-1)+1]+[round(float(x),4) for x in h-(H[I[a.BONES[n][0]]] if a.BONES[n][0] else 0)] for n,h in zip(names,H)]
out=['-- Собрано models/src/game_export.py, руками не менять.','return {',f'\theight = {V[:,1].max():.2f}, front = {-V[:,2].min():.2f},',f'\twalk = {a.SPEED["Walk"]*SC:.2f}, run = {a.SPEED["Run"]*SC:.2f},','\t-- имя, номер родителя, сдвиг от него','\tbones = {']+['\t\t'+lua(b)+',' for b in B]+['\t},','\tmoving = '+lua([I[b]+1 for b in getattr(a,'FALL',())])+',','\tmeshes = {']+['\t\t'+lua(m)+',' for m in M]+['\t},','\t-- кость, светится, угловатая, цвет, место, поворот, размер','\tshapes = {']+['\t\t'+lua(x)+',' for x in S]+['\t},','}','']
open(OUT,'w').write('\n'.join(out)); mv=os.path.join(os.path.dirname(OUT),'../Moves',os.path.basename(OUT)); os.makedirs(os.path.dirname(mv),exist_ok=True)   # движения отдельно: у Roblox предел 200 тысяч знаков на скрипт
open(mv,'w').write('\n'.join([out[0],'return {']+[f'\t{c.pop("name")} = '+lua(c)+',' for c in CL]+['}',''])); assert max(os.path.getsize(OUT),os.path.getsize(mv))<199000; print('GAME',N,'треугольников',[m['tris'] for m in M],'вершин',[m['verts'] for m in M],'фигур',len(S),'байт',os.path.getsize(OUT),'самая длинная строка',max(map(len,out)))
