# Подробная лепка: форма из формул -> сетка в миллион треугольников -> клочья меха, трещины, царапины сдвигом точек
import os; os.environ.setdefault('OPENBLAS_NUM_THREADS','1')
import numpy as np
from sdf import *
from fast import noise,cracks
from numba import set_num_threads
from multiprocessing import get_context
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
_F=None
def _run(q): set_num_threads(1); return _F(q).astype(np.float32)
def field(f,lo,hi,h):   # считаем только рядом с поверхностью: сперва крупная сетка, затем мелкая
    global _F; _F=f; n=[int(np.ceil((b-a)/(8*h))) for a,b in zip(lo,hi)]; H=8*h; lo=A(*lo)
    c=np.stack(np.meshgrid(*[np.arange(k) for k in n],indexing='ij'),-1).reshape(-1,3)
    with get_context('fork').Pool(4) as P:
        d=np.concatenate(P.map(_run,np.array_split(lo+(c+.5)*H,64))); near=np.abs(d)<H*1.25
        o=np.stack(np.meshgrid(*[np.arange(8)]*3,indexing='ij'),-1).reshape(-1,3); q=c[near]; b=np.array_split(q,max(4,len(q)//150)); v=P.map(_run,[lo+(x[:,None]*8+o).reshape(-1,3)*h for x in b],chunksize=1)
    G=np.repeat(np.repeat(np.repeat(np.where(d>0,H,-H).reshape(n).astype(np.float32),8,0),8,1),8,2)
    v=np.concatenate(v).reshape(-1,8,8,8)
    for (i,j,k),x in zip(q*8,v): G[i:i+8,j:j+8,k:k+8]=x
    return G
def surface(f,lo,hi,h,half=True):   # half: считаем правую половину и отражаем
    if half: lo=(0,lo[1],lo[2])
    G=field(f,lo,hi,h); V,F,_,_=marching_cubes(G,0,spacing=(h,)*3); V=V+np.array(lo); F=F[:,::-1]
    if half:
        k=len(V); on=np.abs(V[:,0])<1e-6; V[on,0]=0; m=np.arange(k)+k; m[on]=np.nonzero(on)[0]; W=V*A(-1,1,1); F=np.concatenate([F,m[F][:,::-1]]); V=np.concatenate([V,W]); u=np.zeros(len(V),bool); u[F]=True; r=np.cumsum(u)-1; V,F=V[u],r[F]
    a,b,c=V[F[:,0]],V[F[:,1]],V[F[:,2]]
    if np.einsum('ij,ij',a,np.cross(b,c))<0: F=F[:,::-1]
    return V,F
def normals(V,F):
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.stack([np.bincount(F.ravel(),np.repeat(n[:,i],3),len(V)) for i in range(3)],-1); return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
def smooth(F,x,n):    # среднее по соседям n раз
    e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=len(x); c=np.bincount(e[:,0],minlength=k)+np.bincount(e[:,1],minlength=k); y=x.reshape(k,-1).astype(float)
    for _ in range(n): y=np.stack([(y[:,i]+(np.bincount(e[:,0],y[e[:,1],i],k)+np.bincount(e[:,1],y[e[:,0],i],k))/np.maximum(c,1))/2 for i in range(y.shape[1])],-1)
    return y.reshape(x.shape)
def curve(V,F,N,n,h): return np.einsum('ij,ij->i',V-smooth(F,V,n),N)/h   # + бугор, - впадина
def lic(p,flow,freq,seed,n=9,step=.055):   # пряди: шум, размазанный вдоль направления шерсти
    o=0; w=0
    for s in (1,-1):
        q=p.copy()
        for k in range(n):
            if k or s>0: g=1-k/n; o=o+g*noise(q*freq,seed); w+=g
            q=q+s*step*flow(q)
    return np.clip((o/w-.5)*2.6+.5,0,1)
def scatter(V,F,r,seed,keep=None):   # точки по поверхности не ближе r друг к другу
    g=np.random.default_rng(seed); i=g.permutation(len(V)); 
    if keep is not None: i=i[g.random(len(i))<keep(V[i])] if callable(keep) else i[keep[i]>g.random(len(i))]
    i=i[:200000]; q=V[i]; r=np.broadcast_to(r(q) if callable(r) else r,len(q)).copy(); t=cKDTree(q); dead=np.zeros(len(q),bool); out=[]
    for a in range(len(q)):
        if dead[a]: continue
        out.append(a); dead[t.query_ball_point(q[a],r[a])]=True
    return i[out],r[out]
def tufts(V,N,i,r,flow,seed,long=2.6,wide=.95,k=9,kind='tuft'):
    """Клочья черепицей: у каждого корень, остриё по направлению шерсти и бороздки. Высота, доля до острия, номер клочка."""
    g=np.random.default_rng(seed); S=V[i]; n=N[i]; D=flow(S); D=D-(D*n).sum(1,keepdims=True)*n; D/=np.maximum(np.linalg.norm(D,axis=1,keepdims=True),1e-6); a=g.normal(0,.22,len(S)); X=np.cross(n,D); D,X=D*np.cos(a)[:,None]+X*np.sin(a)[:,None],X*np.cos(a)[:,None]-D*np.sin(a)[:,None]
    L=r*long*g.uniform(.8,1.25,len(S)); w=r*wide*g.uniform(.85,1.15,len(S)); mid=S+D*L[:,None]*.45; _,J=cKDTree(mid).query(V,k=k,workers=4)
    H=np.zeros(len(V)); T=np.zeros(len(V)); B=np.full(len(V),.5); I=np.full(len(V),-1); lift=g.uniform(.75,1.2,len(S)); ph=g.uniform(0,6.28,len(S))
    for j in J.T:
        q=V-S[j]; u=(q*D[j]).sum(1)/L[j]; v=(q*X[j]).sum(1)/w[j]; bend=.35*np.sin(j*1.7)*u*u; v=v-bend
        b=np.where(u<.35,np.sqrt(np.clip(u/.35,0,1)),np.clip((1-u)/.65,0,1)**.85) if kind=='tuft' else np.sqrt(np.clip(1-((u-.4)/.6)**2,0,1))**(.8 if kind=='scale' else .7); s=1-(np.abs(v)/np.maximum(b,1e-3))**2
        gr=.5+.5*np.cos(v/np.maximum(b,.08)*8+ph[j]+2.2*u)   # волоски сходятся к острию
        if kind=='scale': gr=.6*np.exp(-(v/.16)**2)+.4*(1-np.clip(s,0,1))
        if kind=='feather': gr=np.maximum(np.exp(-(v/.09)**2),.45+.45*np.sin((u*L[j]/r[j]*5.5+np.abs(v)*3.2+ph[j])*2.4))   # стержень и бородки ёлочкой
        h=np.where((u>0)&(u<1)&(s>0),(.2+.8*u)*np.clip(s,0,1)**.4*lift[j]*(.8+.2*gr),0)*(np.abs((q*n[j]).sum(1))<r[j]*2.5)*((N*n[j]).sum(1)>.15); m=h>H; H=np.where(m,h,H); T=np.where(m,u,T); I=np.where(m,j,I); B=np.where(m,gr,B)
    return H,T,I,B
