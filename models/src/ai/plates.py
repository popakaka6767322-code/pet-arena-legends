# plates.py откуда куда: волку вторая кость шеи и кости в пластинах гребня и шипах лопаток, сразу со всеми движениями.
# Берёт готовые файлы игры: форма и картинки не меняются, меняется только привязка точек к костям. Нужны numpy и zstandard, они есть в Python из Blender.
# откуда: копия проекта, где у волка ещё 31 кость (коммит 6cf2777). Второй раз на те же файлы не ляжет.
import base64,os,re,sys,numpy as np,zstandard
SRC,DST=sys.argv[1:3]; NAME='AshWolf'; C=np.array([[-1,0,0],[0,0,1],[0,1,0.]])   # Blender: морда к -Y, верх Z. Игра: морда к -Z, верх Y
read=lambda p: open(f'{SRC}/src/{p}',encoding='utf-8',newline='').read().replace('\r\n','\n')
def write(p,t): os.makedirs(os.path.dirname(f'{DST}/src/{p}'),exist_ok=True); open(f'{DST}/src/{p}','w',encoding='utf-8',newline='').write(t)
ss=lambda a,b,x: (lambda q: q*q*(3-2*q))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
unit=lambda v: v/np.linalg.norm(v,axis=-1,keepdims=True)

# ---- читаем волка. Дальше всё в осях Blender, пока не пишем обратно
body=read(f'shared/Creatures/{NAME}.luau'); BONE=re.compile(r'\t\t\{ "(\w+)", (\d+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+) \},\n'); old=[(a,int(b)-1,np.array([float(x) for x in o])) for a,b,*o in BONE.findall(body)]
assert len(old)==31,'у волка уже другие кости'
names=[b[0] for b in old]; up=[b[1] for b in old]; rest=[]
for _,p,o in old: rest.append(o+(rest[p] if p>=0 else 0))
rest=np.array(rest)@C
count=len(os.listdir(f'{SRC}/src/skins/{NAME}')); pieces=''.join(re.search(r'return "([^"]*)"',read(f'skins/{NAME}/{i+1}.luau'))[1] for i in range(count)).split('|')
raw=zstandard.ZstdDecompressor().decompress(base64.b64decode(pieces[0])); info=re.search(r'center = \{ ([^}]*) \}.*?verts = (\d+), tris = (\d+), flat = \d+, corners = (\d+)',body); nv,nt,nc=(int(info[i]) for i in(2,3,4))
words=lambda at,n,c: (lambda x: (x[:n*c]+x[n*c:]*256).reshape(c,n).T)(np.frombuffer(raw,'u1',n*c*2,at).astype(int)); step=words(0,nv,3)
V=(np.cumsum(np.where(step>32767,step-65536,step),0)/500+[float(x) for x in info[1].split(',')])@C; F=np.empty(nt*3,int); new=0
for i,b in enumerate(words(nv*6+nc*4,nt*3,1)[:,0]): F[i]=new-b; new=max(new,F[i]+1)
F=F.reshape(-1,3); tail=len(raw)-nv*8; W=np.zeros((nv,31)); K=np.frombuffer(raw,'u1',nv*8,tail).reshape(8,nv)
for i in range(4): np.add.at(W,(np.arange(nv),K[i]),K[i+4]/16)

# ---- пластины: насколько точка торчит над сглаженным телом, и к какой вершине от неё подъём
E=np.unique(np.sort(np.concatenate([F[:,:2],F[:,1:],F[:,::2]]),1),axis=0); near=np.bincount(E.ravel(),minlength=nv)[:,None]
def smooth(X,times,k=.5):
    for _ in range(times): A=np.zeros_like(X); np.add.at(A,E[:,0],X[E[:,1]]); np.add.at(A,E[:,1],X[E[:,0]]); X=X+k*(A/near-X)
    return X
base=smooth(V,60); N=np.zeros_like(V); n_=np.cross(base[F[:,1]]-base[F[:,0]],base[F[:,2]]-base[F[:,0]]); [np.add.at(N,F[:,i],n_) for i in range(3)]; high=((V-base)*unit(N)).sum(1); h=smooth(high[:,None],1)[:,0]
if (F.shape[0] and high.mean()<0): high,h=-high,-h
side=[[i] for i in range(nv)]; [(side[a].append(b),side[b].append(a)) for a,b in E]; top=np.array([max(s,key=lambda j:h[j]) for s in side])
while (top[top]!=top).any(): top=top[top]
join={t:t for t in np.unique(top)}
def root(x):
    while join[x]!=x: x=join[x]
    return x
for s,a,b in sorted([(min(h[a],h[b]),top[a],top[b]) for a,b in E if top[a]!=top[b]],reverse=True):   # мелкие бугры вливаются в соседний
    a,b=root(a),root(b); lo,hi=(a,b) if h[a]<h[b] else (b,a)
    if a!=b and h[lo]-s<.035: join[lo]=hi
area=np.array([root(t) for t in top]); at=lambda p: area[np.argmin(((V-p)**2).sum(1))]

# ---- уши: тянут только себя, а не бровь и глаз
I={n:i for i,n in enumerate(names)}
for e,x in(('EarL',1),('EarR',-1)):
    a=np.array([.54*x,-3.26,4.65]); way=unit(np.array([.8*x,-3.33,5.34])-a); s=(V-a)@way; far=np.linalg.norm(V-a-s[:,None]*way,axis=1)
    keep=W[:,I[e]]*ss(-.08,.25,s)*(1-ss(.34,.52,far)); W[:,I['Head']]+=W[:,I[e]]-keep; W[:,I[e]]=keep

# ---- шея: грудь, нижняя кость, верхняя кость, голова по порядку вдоль шеи. Раньше её верх держали лопатки
a,b=rest[I['Neck']],rest[I['Head']]; long=np.linalg.norm(b-a); s=(V-a)@unit(b-a)/long; x=np.abs(V[:,0]); NECK2=(a+b)/2
free=np.maximum(ss(.25,.6,s),1-ss(.22,.55,x))*ss(-.35,-.02,s); pool=np.zeros(nv); W=np.c_[W,np.zeros(nv)]; n2=31
for n,share in(('Neck',1.),('Head',1-ss(1.05,1.25,s)),('ScapL',free),('ScapR',free),('Chest',ss(-.3,.1,s))): cut=W[:,I[n]]*share; pool+=cut; W[:,I[n]]-=cut
c0,c1,c2=ss(-.25,.25,s),ss(.3,.72,s),ss(.78,1.16,s)
for i,part in((I['Chest'],1-c0),(I['Neck'],c0*(1-c1)),(n2,c0*c1*(1-c2)),(I['Head'],c0*c1*c2)): W[:,i]+=pool*part
zone=(ss(-.6,-.3,s)*(1-ss(1.3,1.6,s))*(V[:,2]>2.4)*(V[:,1]<-.6))[:,None]; W=W+zone*(smooth(W,4)-W)

# ---- сами пластины: имя, место петли, остриё каждой пластины, насколько охотно поднимается
PLATES=[('Mane1',(0,-2.72,4.72),[(0,-1.95,4.79)],.85),('Mane2',(0,-2.02,4.42),[(0,-1.35,4.51),(.35,-1.83,4.51),(-.35,-1.83,4.51)],1.),('Mane3',(0,-1.36,4.16),[(0,-.83,4.17),(.33,-1.17,4.18),(-.31,-1.15,4.18)],1.),
    ('Ridge1',(0,-.62,3.84),[(0,-.06,3.9),(-.32,-.41,3.86),(.33,-.41,3.86)],.7),('Ridge2',(0,.1,3.7),[(.24,.64,3.83),(-.25,.65,3.83),(-.52,.48,3.63),(.53,.49,3.64)],.8),('Ridge3',(0,.8,3.66),[(0,1.26,3.82),(.42,1.45,3.64),(-.42,1.46,3.64)],.55),
    ('SpikeL',(.62,-1.72,4.02),[(.78,-1.52,4.49)],1.),('SpikeR',(-.62,-1.72,4.02),[(-.78,-1.54,4.5)],1.)]
skin=W.copy(); P=np.zeros((nv,len(PLATES)))
for i,(n,pin,tips,_) in enumerate(PLATES):
    mine=np.isin(area,[at(np.array(t)) for t in tips])
    P[:,i]=mine*(ss(.1,.3,high)*ss(3.8,4.1,V[:,2]) if n[:5]=='Spike' else ss(.02,.09,high)*ss(pin[1]-.02,pin[1]+.14,V[:,1])*(1-ss(.5,.62,x))*(1-ss(.42,.6,np.min([np.linalg.norm((V-t)*[1,.75,1],axis=1) for t in tips],0))))   # вокруг своих острий, не захватывая бока
P=.5*P+.5*smooth(P,1)
for i,(n,_,tips,_) in enumerate(PLATES):   # всё, что за задним краем пластины, уже соседняя: иначе между ними тянется перепонка
    if n[:5]!='Spike': P[:,i]*=1-ss(.03,.1,np.min([V[:,1]-t[1]+1.2*np.abs(V[:,0]-t[0]) for t in tips],0))
P/=np.maximum(P.sum(1),1)[:,None]; W=np.c_[W*(1-P.sum(1))[:,None],P]

# ---- новый список костей: вторая шея сразу за первой, пластины в конце
pins=np.array([p[1] for p in PLATES]); allr=np.r_[rest,[NECK2],pins]; order=[*range(4),31,*range(4,31),*range(32,32+len(PLATES))]; label=names+['Neck2']+[p[0] for p in PLATES]
parent=up+[I['Neck']]+[None]*len(PLATES); parent[I['Head']]=31

# ---- движения. Повороты: матрицы в осях Blender относительно родителя
def mat(q): q=unit(q); x,y,z,w=np.moveaxis(q,-1,0); return np.stack([np.stack([1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],-1),np.stack([2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],-1),np.stack([2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)],-1)],-2)
def quat(R):   # ближайший кватернион к матрице
    K_=np.empty(R.shape[:-2]+(4,4)); g=lambda i,j: R[...,i,j]
    K_[...,0,:]=np.stack([g(0,0)-g(1,1)-g(2,2),g(0,1)+g(1,0),g(0,2)+g(2,0),g(2,1)-g(1,2)],-1); K_[...,1,:]=np.stack([g(0,1)+g(1,0),g(1,1)-g(0,0)-g(2,2),g(1,2)+g(2,1),g(0,2)-g(2,0)],-1)
    K_[...,2,:]=np.stack([g(0,2)+g(2,0),g(1,2)+g(2,1),g(2,2)-g(0,0)-g(1,1),g(1,0)-g(0,1)],-1); K_[...,3,:]=np.stack([g(2,1)-g(1,2),g(0,2)-g(2,0),g(1,0)-g(0,1),g(0,0)+g(1,1)+g(2,2)],-1)
    return np.linalg.eigh(K_)[1][...,-1]
def turn(axis,deg): a_=np.radians(deg)/2; return mat(np.r_[unit(np.array(axis,float))*np.sin(a_),np.cos(a_)])
def half(q,k=.5): q=q*np.where(q[...,3:]<0,-1,1); a_=np.arccos(np.clip(q[...,3:],-1,1)); s_=np.sin(a_); return np.concatenate([np.where(s_>1e-6,q[...,:3]/np.maximum(s_,1e-9)*np.sin(a_*k),q[...,:3]*k),np.cos(a_*k)],-1)
def world(R,T):   # места и повороты всех костей шкуры
    G,M=[None]*32,[None]*32
    for i in [*range(4),31,*range(4,31)]:
        p=parent[i]; o=(allr[i]-(allr[p] if p>=0 else 0))+T[:,i]
        G[i],M[i]=(R[:,i],o) if p<0 else (G[p]@R[:,i],M[p]+np.einsum('nij,nj->ni',G[p],o))
    return np.stack(G,1),np.stack(M,1)
LOOPS=('Idle','Walk','Run'); S=lambda t,k=1,p=0: np.sin(2*np.pi*(k*t+p)); env=lambda t,a,b,c,d: ss(a,b,t)*(1-ss(c,d,t))
def keys(T,v):   # плавно от одного значения к другому
    T,v=np.array(T,float),np.array(v,float)
    def f(t): i=np.clip(np.searchsorted(T,t,'right')-1,0,len(T)-2); return v[i]+(v[i+1]-v[i])*ss(0,1,(t-T[i])/(T[i+1]-T[i]))
    return f
# насколько встают пластины, градусы; t от 0 до 1, k: номер пластины от головы к хвосту
MOOD={
    'Idle':(lambda t,k: 6+5*S(t,3,-.1-.04*k)+16*env((t-.012*k)%1,.13,.17,.24,.36)+19*env((t-.012*k)%1,.6,.64,.7,.84),0),                     # дышит, дважды настораживается
    'Walk':(lambda t,k: 8+6*S(t,2,-.09*k),0),'Run':(lambda t,k: 18+14*S(t,1,-.13*k),0),                                                         # волна от головы к хвосту
    'Attack':(keys((0,.16,.27,.38,.45,.56,.70,.84,1),(0,24,42,14,0,36,26,10,0)),.014),'Hit':(keys((0,.14,.32,.58,1),(0,44,26,10,0)),.02),
    'Faint':(keys((0,.12,.30,.42,.56,.66,.76,1),(0,26,10,22,4,10,1,-2)),.012),'Cast':(keys((0,.18,.34,.45,.52,.72,.86,1),(0,14,28,44,40,34,10,0)),.014),
    'Buff':(keys((0,.14,.3,.42,.68,.8,1),(0,-2,20,46,44,12,0)),.02),'Ultimate':(keys((0,.13,.24,.34,.40,.45,.52,.66,.82,1),(0,12,32,44,36,0,40,22,7,0)),.012),
    'Scene':(keys(np.array((0,.22,.45,.72,.92,1.16,1.3,1.48,1.58,1.74,1.95,2.2,2.34,2.48,2.56,2.72,3.,3.3,3.6,4.))/4,(0,22,40,38,40,46,8,2,4,16,24,42,46,44,0,42,28,20,14,0)),.005)}
SHAKE={'Attack':(5.7,5,.46,.5,.62,.76),'Cast':(7,3.5,.44,.5,.68,.78),'Buff':(4,4,.38,.46,.62,.7),'Scene':(26,3,.05,.09,.16,.2)}   # дрожь: сколько раз за движение, градусы, когда
moves=read(f'shared/Moves/{NAME}.luau'); gap=0; low,highest=99,-99; weight=[]
def swing(clip,sec,n,A,up_,k,gain):   # пластина на пружине: тянется к нужному углу, а рывки тела её мотают
    mood,lag=MOOD[clip]; loop=clip in LOOPS; fine=max(1,round(240*sec/(n-1))); N_=(n-1)*fine; dt=sec/N_; t=np.arange(N_+1)/N_; late=t if loop else np.maximum(0,t-lag*k); want=np.radians(gain)*mood(late,k) if loop else np.radians(gain)*mood(late)
    if clip in SHAKE: c,d,*e=SHAKE[clip]; want=want+np.radians(d*gain)*S(t,c,-.11*k)*env(t,*e)
    push=np.interp(t,np.linspace(0,1,n),np.clip(-(A*up_).sum(1)/.45,-220,220))*.6; w_=2*np.pi*(5 if loop else 6); cur=float(want[0]); vel=0.; out=np.zeros(N_+1)
    for lap in range(max(1,round(3/sec)) if loop else 1):
        for j in range(N_+1): out[j]=cur; vel+=dt*(w_*w_*(want[j]-cur)-.84*w_*vel+push[j]); cur+=dt*vel
    out=np.degrees(out[::fine])
    if loop: out-=(out[-1]-out[0])*np.linspace(0,1,n)   # конец круга точно сходится с началом
    elif clip!='Faint': out*=1-ss(.85,1,np.linspace(0,1,n))
    return 46*np.tanh(out/46)*np.where(out<0,.5,1)
def bake(m):
    global gap,low,highest
    clip,sec,n=m[1],float(m[2]),int(m[3]); d=np.frombuffer(base64.b64decode(m[4]),'<i2').astype(float); R=C.T@mat(d[:n*31*4].reshape(n,31,4)/32767)@C; shift=d[n*31*4:].reshape(n,3,3)/2000@C
    T=np.zeros((n,32,3)); T[:,[0,I['ScapL'],I['ScapR']]]=shift; R=np.concatenate([R,np.repeat(np.eye(3)[None,None],n,0)],1); loop=clip in LOOPS; tt=np.linspace(0,1,n); old_=R.copy()
    # шея гнётся дугой: нижняя кость начинает чуть раньше, верхняя догоняет, голова смотрит туда же, куда раньше
    q=quat(R[:,I['Neck']]); [q.__setitem__(i,-q[i]) for i in range(1,n) if q[i]@q[i-1]<0]; f=tt*(n-1)+.035*(n-1)/sec; f=f%(n-1) if loop else np.minimum(f,n-1); i=np.minimum(f.astype(int),n-2); ahead=unit(q[i]+(q[i+1]-q[i])*(f-i)[:,None])
    low_=mat(half(ahead)); R[:,31]=np.swapaxes(low_,1,2)@R[:,I['Neck']]; R[:,I['Neck']]=low_
    G,M=world(R,T); add=[]
    for k,(name,pin,_,gain) in enumerate(PLATES):
        j=31+1+k; j_=np.argsort(((V-pin)**2).sum(1))[:12]; w=skin[j_].mean(0); w/=w.sum(); spot=sum(w[b][...,None]*(M[:,b]+np.einsum('nij,j->ni',G[:,b],np.array(pin)-allr[b])) for b in range(32) if w[b]>0)   # где петля на самой шкуре
        if parent[j] is None: fit[k].append([np.linalg.norm(M[:,b]+np.einsum('nij,j->ni',G[:,b],np.array(pin)-allr[b])-spot,axis=1).max() if w[b]>.1 else 9 for b in range(32)]); continue
        b=parent[j]; qs=quat(G); ref=qs[:,b]; mix=sum(w[c]*qs[:,c]*np.where((qs[:,c]*ref).sum(1)<0,-1,1)[:,None] for c in range(32) if w[c]>0); home=mat(unit(mix)); gap=max(gap,np.linalg.norm(M[:,b]+np.einsum('nij,j->ni',G[:,b],np.array(pin)-allr[b])-spot,axis=1).max())
        p3=np.concatenate([spot[-2:-1],spot,spot[1:2]]) if loop else np.concatenate([spot[:1],spot,spot[-1:]]); A=(p3[2:]-2*p3[1:-1]+p3[:-2])/(sec/(n-1))**2
        spike=name[:5]=='Spike'; way=np.array([1. if name[-1]=='L' else -1.,0,0]) if spike else None; lie=home@(np.array([.3*way[0],.2,-.9]) if spike else np.array([0,0,1.])); ang=swing(clip,sec,n,A,-lie if spike else lie,1.5 if spike else k,gain)
        low,highest=min(low,ang.min()),max(highest,ang.max())
        D=np.array([turn((0,1,0),(1 if way[0]>0 else -1)*a_*.75)@turn((1,0,0),-a_*.45) if spike else turn((1,0,0),a_) for a_ in ang]); add.append(np.swapaxes(G[:,b],1,2)@home@D)
    if None in parent: return ''
    R=np.concatenate([R]+[x[:,None] for x in add],1)[:,order]; Q=quat(C@R@C.T); Q*=np.where(Q[:1,:,3:]<0,-1,1)
    for i in range(1,n): Q[i]*=np.where((Q[i]*Q[i-1]).sum(1)<0,-1,1)[:,None]
    data=base64.b64encode(np.round(Q*32767).astype('<i2').tobytes()+d[n*31*4:].astype('<i2').tobytes()).decode(); return f'{m[1]} = {{ seconds = {m[2]}, frames = {m[3]}, data = "{data}"'
CLIP=re.compile(r'(\w+) = \{ seconds = ([\d.]+), frames = (\d+), data = "([^"]*)"'); fit=[[] for _ in PLATES]
for m in CLIP.finditer(moves): bake(m)
for k in range(len(PLATES)): worst=np.max(fit[k],0); parent[32+k]=int(np.argmin(worst)); print(f'{PLATES[k][0]}: держится за {label[parent[32+k]]}, петля отходит от шкуры не дальше {worst.min():.3f}, точек {(P[:,k]>.5).sum()}')
moves=CLIP.sub(bake,moves); print(f'пластины ходят от {low:.0f} до {highest:.0f} градусов; файл движений {len(moves)}'); assert len(moves)<199000

# ---- пишем: сетка с новыми весами, кости, запасная фигура, кристаллы
k=np.argsort(-W,1,kind='stable')[:,:4]; w=np.take_along_axis(W,k,1); w/=w.sum(1,keepdims=True); w=np.round(w*16).astype(int); w[:,0]+=16-w.sum(1); place={o:i for i,o in enumerate(order)}; k=np.where(w>0,np.vectorize(place.get)(k),0); assert w.min()>=0
pieces[0]=base64.b64encode(zstandard.ZstdCompressor(level=22).compress(raw[:tail]+k.astype('u1').T.tobytes()+w.astype('u1').T.tobytes())).decode(); text='|'.join(pieces); line=read(f'skins/{NAME}/1.luau').split('\n')[0]; assert -(-len(text)//190000)==count
for i in range(count): write(f'skins/{NAME}/{i+1}.luau',f'{line}\nreturn "{text[i*190000:(i+1)*190000]}"\n')
rows=''.join('\t\t{ "%s", %d, %s },\n'%(label[o],place[parent[o]]+1 if parent[o]>=0 else 0,', '.join(repr(round(float(v),4)+0.) for v in (allr[o]-(allr[parent[o]] if parent[o]>=0 else 0))@C.T)) for o in order)
first,last=[(m.start(),m.end()) for m in BONE.finditer(body)][::30]; body=body[:first[0]]+rows+body[last[1]:]
body=re.sub(r'moving = \{ (\d+), (\d+) \}',lambda m: 'moving = { %d, %d }'%tuple(place[int(x)-1]+1 for x in m.groups()),body); head,figures=body.split('\tshapes = {\n'); body=head+'\tshapes = {\n'+re.sub(r'(\t\t\{ )(\d+)(, )',lambda m: m[1]+str(place[int(m[2])])+m[3],figures); write(f'shared/Creatures/{NAME}.luau',body); write(f'shared/Moves/{NAME}.luau',moves)
gems=read('shared/Crystals.luau'); a=gems.index(f'\t{NAME} = {{'); b=gems.index('\n\t},',a)
def gem(m): p=np.array([float(x) for x in m[3].split(',')[:3]])@C; i=np.argsort(((V-p)**2).sum(1))[:6]; b=int(np.argmax(W[i].sum(0))); return f'{m[1]}{place[b if b>30 else int(m[2])-1]+1}, {m[3]}'   # кристалл на пластине ходит вместе с ней
write('shared/Crystals.luau',gems[:a]+re.sub(r'(\t\t\{ )(\d+), ([^}]*)',gem,gems[a:b])+gems[b:])
print('костей',len(order),'петли отходят не дальше %.3f'%gap)
