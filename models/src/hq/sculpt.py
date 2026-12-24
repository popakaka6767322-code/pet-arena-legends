# sculpt.py модуль [часть...]: подробная лепка каждой части -> hi/имя_часть.npz; быстрый просмотр делает look.py
import sys,os,time,importlib; from hikit import *; import hikit
N=sys.argv[1]; s=importlib.import_module(N); os.makedirs('hi',exist_ok=True)
PART=s.PARTS
def even(f,lo,hi):   # симметричную деталь лепим по половине и отражаем. Считаем в отдельном процессе: иначе numba виснет в процессах лепки
    r,w=os.pipe()
    if os.fork()==0:
        try: P=np.array(lo)+np.random.RandomState(0).rand(100,20,60,3)*(np.array(hi)-lo); a,b=f(P),f(P*[-1,1,1]); os.write(w,b'1' if ((np.minimum(a,b)<.05)&(np.abs(a-b)>.06)&(a*b<0)).mean()<1e-4 else b'0')
        finally: os._exit(0)
    os.close(w); os.wait(); v=os.read(r,1); assert v,'проверка симметрии упала'; return v==b'1'
for name,f,lo,hi,h,hl,tris,flat,det,col in PART:
    if sys.argv[2:] and name not in sys.argv[2:]: continue
    t=time.time(); Q=getattr(s,'DIRECT',{}).get(name); V=np.zeros((0,3)); F=np.zeros((0,3),int); K=np.zeros(0,int)
    if f: V,F=surface(f,lo,hi,h,half=lo[0]==-hi[0] and even(f,lo,hi)); V=smooth(F,V,1); K=np.full(len(V),-1)
    if Q:
        a,b,k,tt,xx=s.fast.histrips(Q[0],h); r=[x[:0] for x in (tt,tt,xx,k)] if not f else s.fast.nearest(V,Q[0]); s.S.dir=(Q[0],np.r_[r[0],tt*0],np.r_[r[1],tt],np.r_[r[2],xx],np.r_[r[3],k//2].astype(int)); F=np.r_[F,b+len(V)]; V=np.r_[V,a]; K=np.r_[K,k]
    else: s.S.dir=None
    N0=normals(V,F); t1=time.time(); D,X=det(V,F,N0,h); V2=V+N0*D[:,None]; n=normals(V2,F); cv=smooth(F,curve(V2,F,n,3,h),2); c2=smooth(F,curve(V2,F,n,12,h),2); c,ro,me,em=col(V,N0,n,cv,c2,X)
    np.savez(f'hi/{N}_{name}.npz',K=K,V=V2.astype('f4'),F=F.astype('i4'),L=(V+(0 if flat else N0*smooth(F,D,90)[:,None])).astype('f4'),c=np.clip(c,0,1).astype('f4'),m=np.stack([ro,me,em],1).clip(0,1).astype('f4')); print(name,len(V),len(F),'форма %.0f с, мелочи %.0f с'%(t1-t,time.time()-t1),flush=True)
