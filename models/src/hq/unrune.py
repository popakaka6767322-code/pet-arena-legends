# unrune.py папка_skins имя ...: стирает с картинок модели знаки, которые принимают за нацистские: Одал, Совило, Альгиз, загнутые лучи вокруг центра.
# Их нарисовала нейросеть вместе с остальной картинкой. Меняет только блоки, где были знаки, остальное байт в байт. Запускать один раз после выгрузки модели, Python с numpy и zstandard.
import numpy as np,zstandard,base64,re,sys,os
# сторона картинки, есть ли металл и снег (как в skin у модели), стирать ли только светящееся, и где знаки: слева, сверху, справа, снизу
WHERE=dict(
    RuneRhino=(1024,1,0,1,[(50,278,107,340),(31,283,62,348),(0,213,46,251),(58,106,113,181),(20,132,46,162),(638,48,673,85),(804,30,856,86),(924,214,980,267),(901,203,937,251),(547,410,595,447),(645,418,682,449),(675,388,729,434),
        (8,698,42,728),(364,751,391,770),(335,956,369,979),(197,989,229,1023),(489,803,521,823),(696,554,742,584),(774,591,814,619),(747,643,781,669),(917,680,944,706),(744,735,776,762),(612,940,643,969),(615,833,649,865)]),
    Minotaur=(1024,1,0,0,[(246,594,306,652),(168,385,210,430)]), Portal=(768,1,1,0,[(57,391,79,419)]), FloorOldForest=(1024,0,0,0,[(363,399,448,486)]), FloorSkyLimit=(1024,1,0,0,[(363,399,448,486)]))
ZZ=[]
for d in range(15):
    for t in range(max(0,d-7),min(7,d)+1): r,c=(d-t,t) if d%2 else (t,d-t); ZZ.append(r*8+c)
M=np.array([[(np.sqrt(1/8) if f==0 else .5)*np.cos((2*p+1)*f*np.pi/16) for p in range(8)] for f in range(8)])   # косинусное преобразование, как в codec.py
def steps(q): y=np.array([[1+.28*(u+v)+.045*(u*u+v*v) for u in range(8)] for v in range(8)]); y[0,0]=.5; return y*q
def dec(k,q,h):
    c=np.zeros((len(k),64)); c[:,ZZ]=k; c=c.reshape(-1,8,8)*steps(q)*8; return np.clip(M.T@c@M+128,0,255).reshape(h//8,h//8,8,8).transpose(0,2,1,3).reshape(h,h)
def enc(x,q,dz=.36):
    h=len(x); b=(x-128).reshape(h//8,8,h//8,8).transpose(0,2,1,3).reshape(-1,8,8); k=M@b@M.T/8/steps(q); k=np.sign(k)*np.floor(np.abs(k)+np.where(np.arange(64).reshape(8,8)>0,1-.5-dz*.4,.5)); return np.clip(k,-127,127).reshape(-1,64)[:,ZZ].astype('i1')
def split(raw,SIZES):
    at=0; L=[]
    for h in SIZES:
        n=h*h//64; c=np.frombuffer(raw,'u1',n,at); k=np.zeros((n,64),'i1')
        for i in range(c.max()): k[:,i]=np.frombuffer(raw,'i1',n,at+n*(i+1))
        L.append(np.where(np.arange(64)<c[:,None],k,0).astype('i1')); at+=n*(int(c.max())+1)
    assert at==len(raw); return L
def pack(L):
    o=b''
    for k in L: n=np.where(k.any(1),64-np.argmax(k[:,::-1]!=0,1),0).astype('u1'); o+=n.tobytes()+b''.join(k[:,i].tobytes() for i in range(n.max()))
    return zstandard.ZstdCompressor(level=22).compress(o)
near=lambda a:np.stack([np.roll(a,s,x) for x in(0,1) for s in(1,-1)])
def grow(m,n):
    for _ in range(n): m=m|near(m).any(0)
    return m
def heal(x,hole,bad,rng,rough,SIGNS,side):   # дырку затягивает тем, что вокруг; раскалённое рядом (bad) в счёт не идёт
    x=x.copy(); s_=side//len(x)
    for a,b,c,d in SIGNS:
        part=np.s_[max(0,b//s_-8):d//s_+9,max(0,a//s_-8):c//s_+9]; H=hole[part]; ok=~H&~bad[part]; v=np.where(ok,x[part],0.); w=ok.astype(float)
        for _ in range(400):
            n=near(v*w).sum(0); k=near(w).sum(0); v=np.where(H&(k>0),n/np.maximum(k,1e-9),v); w=np.where(H&(k>0),1.,w)
        n=rng.normal(size=v.shape)
        for _ in range(3): n=(n+near(n).sum(0))/5   # лёгкая шероховатость камня, иначе пятно гладкое
        x[part]=np.where(H,v+n/n.std()*rough,x[part])
    return x
for name in sys.argv[2:]:
    side,metal,snow,lit,SIGNS=WHERE[name]; SIZES=[side//4]*(2+metal)+[side//2]*2+[side]*3+[side//2]*snow; Q=[2.5]*(2+metal)+[2.6]*2+[2,4.5,4.5]+[6]*snow; ROUGH=[0,3]+[0]*metal+[1.5]*2+[3,0,0]   # свечение, блеск, металл, рельеф (2), яркость, синева, краснота, снег: как в Skin.luau
    D=f'{sys.argv[1]}/{name}'; F=sorted(os.listdir(D),key=lambda f:int(f.split('.')[0])); t=''.join(re.search('return "(.*)"',open(f'{D}/{f}',encoding='utf-8').read(),re.S).group(1) for f in F)
    LINE=open(f'{D}/{F[0]}',encoding='utf-8').readline().strip(); *mesh,last=t.split('|'); L=split(zstandard.ZstdDecompressor().decompress(base64.b64decode(last),max_output_size=1<<26),SIZES); X=[dec(k,q,h) for k,q,h in zip(L,Q,SIZES)]; c=4+metal
    hot=X[0].repeat(4,0).repeat(4,1)>40
    if lit: hot|=1.403*(X[c+2]-128)-1.773*(X[c+1]-128)>34   # красного заметно больше синего
    box=np.zeros((side,side),bool)
    for a,b,c_,d in SIGNS: box[b:d,a:c_]=1
    hole=grow(hot&box,4)&grow(box,2) if lit else box; bad=hot&~hole; rng=np.random.default_rng(1); N=0
    for i,(h,q,rough) in enumerate(zip(SIZES,Q,ROUGH)):
        s=side//h; less=lambda m:m.reshape(h,s,h,s).any((1,3)); m=less(hole); new=enc(heal(X[i],m,less(bad)&~m,rng,rough,SIGNS,side),q); k=m.reshape(h//8,8,h//8,8).any((1,3)).ravel(); L[i]=L[i].copy(); L[i][k]=new[k]; N+=k.sum()
    t='|'.join(mesh+[base64.b64encode(pack(L)).decode()]); [os.remove(f'{D}/{f}') for f in F]
    for i in range(0,len(t),190000): open(f'{D}/{i//190000+1}.luau','w',encoding='utf-8',newline='\n').write(f'{LINE}\nreturn "{t[i:i+190000]}"\n')
    print(name,'стёрто точек',hole.sum(),'блоков изменено',N,'знаков в файлах',len(t))
