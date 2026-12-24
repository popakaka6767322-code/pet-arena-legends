# sculpt.py модуль [часть...]: подробная лепка каждой части -> hi/имя_часть.npz; быстрый просмотр делает look.py
import sys,time,importlib; from hikit import *; import hikit
N=sys.argv[1]; s=importlib.import_module(N); os.makedirs('hi',exist_ok=True)
PART=s.PARTS
for name,f,lo,hi,h,hl,tris,flat,det,col in PART:
    if sys.argv[2:] and name not in sys.argv[2:]: continue
    t=time.time(); V,F=surface(f,lo,hi,h); N0=normals(V,F); t1=time.time(); D,X=det(V,F,N0,h); V2=V+N0*D[:,None]; n=normals(V2,F); cv=curve(V2,F,n,3,h); c2=curve(V2,F,n,12,h); c,ro,me,em=col(V,N0,n,cv,c2,X)
    np.savez(f'hi/{N}_{name}.npz',V=V2.astype('f4'),F=F.astype('i4'),L=(V+(0 if flat else N0*smooth(F,D,90)[:,None])).astype('f4'),c=np.clip(c,0,1).astype('f4'),m=np.stack([ro,me,em],1).clip(0,1).astype('f4')); print(name,len(V),len(F),'форма %.0f с, мелочи %.0f с'%(t1-t,time.time()-t1),flush=True)
