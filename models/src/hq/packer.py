# Укладка кусков выкройки в квадрат: растровая, без нахлёстов, с поворотами. Ищет самый крупный масштаб, который влезает
import numpy as np,math
from numba import njit,prange
@njit(cache=True)
def raster(T,w,h,pad):   # клетки 2x2 точки, задетые треугольниками с полем pad точек
    M=np.zeros((h,w),np.uint8)
    for t in range(len(T)):
        x0,y0,x1,y1,x2,y2=T[t,0,0],T[t,0,1],T[t,1,0],T[t,1,1],T[t,2,0],T[t,2,1]; r=pad+1.
        for j in range(max(int((min(y0,y1,y2)-r)//2),0),min(int((max(y0,y1,y2)+r)//2)+1,h)):
            for i in range(max(int((min(x0,x1,x2)-r)//2),0),min(int((max(x0,x1,x2)+r)//2)+1,w)):
                if M[j,i]: continue
                px,py=2*i+1.,2*j+1.; s0=(x1-x0)*(py-y0)-(y1-y0)*(px-x0); s1=(x2-x1)*(py-y1)-(y2-y1)*(px-x1); s2=(x0-x2)*(py-y2)-(y0-y2)*(px-x2)
                if (s0>0 and s1>0 and s2>0) or (s0<0 and s1<0 and s2<0): M[j,i]=1; continue
                for ax,ay,bx,by in ((x0,y0,x1,y1),(x1,y1,x2,y2),(x2,y2,x0,y0)):
                    ux,uy=bx-ax,by-ay; l=ux*ux+uy*uy; c=min(max(((px-ax)*ux+(py-ay)*uy)/l,0.),1.) if l>1e-12 else 0.; dx,dy=px-ax-c*ux,py-ay-c*uy
                    if dx*dx+dy*dy<r*r: M[j,i]=1; break
    return M
@njit(cache=True,parallel=True)
def fit(G,ys,xs,w,h,free):   # самое низкое место, где кусок не задевает занятое
    Z=G.shape[0]; best=np.full(Z,Z,np.int64)
    for y in prange(Z-h+1):
        for x in range(Z-w+1):
            ok=True
            for k in range(len(ys)):
                if G[y+ys[k],x+xs[k]]: ok=False; break
            if ok: best[y]=x; break
    for y in range(Z-h+1):
        if best[y]<Z: return y,best[y]
    return -1,-1
@njit(cache=True)
def texels(T,Z):   # какому треугольнику принадлежит каждая точка картинки и её доли
    I=np.full((Z,Z),-1,np.int64); B=np.zeros((Z,Z,3)); D=np.full((Z,Z),9.)
    for t in range(len(T)):
        x0,y0,x1,y1,x2,y2=T[t,0,0],T[t,0,1],T[t,1,0],T[t,1,1],T[t,2,0],T[t,2,1]; w=(x1-x0)*(y2-y0)-(x2-x0)*(y1-y0)
        if abs(w)<1e-9: continue
        l0,l1,l2=math.hypot(x2-x1,y2-y1),math.hypot(x0-x2,y0-y2),math.hypot(x1-x0,y1-y0)
        for j in range(max(int(min(y0,y1,y2)-1.5),0),min(int(max(y0,y1,y2)+2),Z)):
            for i in range(max(int(min(x0,x1,x2)-1.5),0),min(int(max(x0,x1,x2)+2),Z)):
                px,py=i+.5,j+.5; b=((px-x0)*(y2-y0)-(x2-x0)*(py-y0))/w; c=((x1-x0)*(py-y0)-(px-x0)*(y1-y0))/w; a=1-b-c
                d=max(-a*abs(w)/max(l0,1e-9),-b*abs(w)/max(l1,1e-9),-c*abs(w)/max(l2,1e-9),0.)   # на сколько точек вне треугольника
                if d<.8 and d<D[j,i]: D[j,i]=d; I[j,i]=t; B[j,i,0]=a; B[j,i,1]=b; B[j,i,2]=c
    return I,B
def pack(uv,own,Z=1024,pad=1.,fill=.86):
    """uv: точки треугольников подряд, own: номер куска каждой точки. Возвращает новые места в точках картинки и масштаб."""
    ids=[np.nonzero(own==i)[0] for i in range(own.max()+1)]; ids=[i for i in ids if len(i)]; base=[]
    for i in ids:
        p=uv[i]; c=p-p.mean(0); best=None
        for a in np.radians(np.arange(0,90,6)):
            q=c@np.array([[cos,-sin],[sin,cos]]) if (cos:=math.cos(a)) is not None and (sin:=math.sin(a)) is not None else 0; z=np.ptp(q,axis=0); s=z[0]*z[1]
            if best is None or s<best[0]: best=(s,q)
        q=best[1]; q=q if np.ptp(q[:,0])>=np.ptp(q[:,1]) else np.stack([q[:,1],-q[:,0]],1); base.append(q-q.min(0))
    T=uv.reshape(-1,3,2); e,f=T[:,1]-T[:,0],T[:,2]-T[:,0]; area=np.abs(e[:,0]*f[:,1]-e[:,1]*f[:,0]).sum()/2; t=Z*math.sqrt(fill/area); order=np.argsort([-(np.ptp(q[:,0])+2*np.ptp(q[:,1])) for q in base]); N=Z//2
    while True:
        G=np.zeros((N,N),np.uint8); out=np.zeros_like(uv); ok=True
        for k in order:
            q=base[k]*t+pad+1; best=None; W=q.max(0)+pad+1
            for turn in (0,1):
                r=q if turn==0 else np.stack([W[1]-q[:,1],q[:,0]],1); wh=W if turn==0 else W[::-1]; w,h=[int(math.ceil(v/2))+1 for v in wh]
                if w>N or h>N: continue
                M=raster(r.reshape(-1,3,2).astype(float),w,h,pad); ys,xs=np.nonzero(M); g=np.random.default_rng(0).permutation(len(ys)); y,x=fit(G,ys[g],xs[g],w,h,None)
                if y>=0 and (best is None or y+h<best[0]): best=(y+h,y,x,r,M,w,h)
            if best is None: ok=False; break
            _,y,x,r,M,w,h=best; G[y:y+h,x:x+w]|=M; out[ids[k]]=r+[2*x,2*y]
        if ok: return out,t,G.mean()
        t*=.97
if __name__=='__main__':
    import time; d=np.load('pack.npz'); pack(d['uv'][:300],d['own'][:300]); a=time.time(); o,t,g=pack(d['uv'],d['own']); print('масштаб',round(t),'занято',round(float(g),2),'%.1f с'%(time.time()-a),o.min(),o.max())
