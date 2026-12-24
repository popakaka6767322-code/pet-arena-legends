# mk.py имя: GLB из генератора -> hq/hi/x<имя>2_Body.npz (лёгкая сетка и подробное облако точек с цветом, рельефом и свечением)
import time; from aikit import *; from glb import load; from hikit import normals; from fast_simplification import simplify; from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
N=sys.argv[1]; cf=conf(N); T0=time.time(); K=cf.K; g=np.random.default_rng(1)
V,F,U,Nn,I=load(getattr(cf,'GLB',f'{D}/glb/{N}.glb')); t=radians(getattr(cf,'ROT',0)); V=V@A((cos(t),-sin(t),0),(sin(t),cos(t),0),(0,0,1)).T; k=10/np.ptp(V[:,2]); V=(V-[0,0,V[:,2].min()])*k
u,i,inv=np.unique(np.round(V,4),axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); P=V[i]; Fw=inv[F]; ok=(Fw[:,0]!=Fw[:,1])&(Fw[:,1]!=Fw[:,2])&(Fw[:,0]!=Fw[:,2]); T,W=Fw[ok],U[F][ok]
e=np.r_[T[:,:2],T[:,1:]]; nc,lab=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(P),len(P))),directed=False); a3=lambda P,T: np.linalg.norm(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]),axis=1); ar=np.bincount(lab[T[:,0]],a3(P,T),nc)/a3(P,T).sum()
if hasattr(cf,'cut'): k=cf.cut(P[T].mean(1)); T,W=T[~k],W[~k]; print('вырезано',k.sum())
k=ar[lab[T[:,0]]]>getattr(cf,'DUST',2e-5); print('кусков',nc,'крупных',(ar>.001).sum(),np.sort(ar)[::-1][:8].round(3),'мелочи убрано',(~k).sum()); T,W=T[k],W[k]
if hasattr(cf,'warp'): P=cf.warp(P)
P=cf.to(P); Nv=normals(P,T); A3=a3(P,T); w=A3*(cf.dense(cf.back(P[T].mean(1))) if hasattr(cf,'dense') else 1); k=g.choice(len(T),getattr(cf,'POINTS',2_000_000),p=w/w.sum()); r=g.random((len(k),2)); f=r.sum(1)>1; r[f]=1-r[f]; B=np.c_[1-r.sum(1),r][...,None]; at=lambda X: (X*B).sum(1)
p=at(P[T[k]]); uv=at(W[k]); n=at(Nv[T[k]]); unit=lambda x: x/np.maximum(np.linalg.norm(x,axis=1,keepdims=True),1e-12); n=unit(n)
e1,e2=P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]; u1,u2=W[:,1]-W[:,0],W[:,2]-W[:,0]; det=u1[:,0]*u2[:,1]-u1[:,1]*u2[:,0]; det=np.where(np.abs(det)<1e-14,1e-14,det)[:,None]; Tg=((e1*u2[:,1:]-e2*u1[:,1:])/det)[k]; Bt=((e2*u1[:,:1]-e1*u2[:,:1])/det)[k]
tx=lambda k: np.asarray(I[k],np.float32)/255; nm=pick(tx('normal'),uv)*2-1; t=unit(Tg-n*(Tg*n).sum(1,keepdims=True)); b=-unit(Bt-n*(Bt*n).sum(1,keepdims=True)); nn=unit(t*nm[:,:1]+b*nm[:,1:2]+n*np.maximum(nm[:,2:],.2))
c,m=paint(cf,p,n,pick(tx('color'),uv),pick(tx('mr'),uv)); print('облако %.0f с, светится %.1f%%'%(time.time()-T0,100*m[:,2].mean()),flush=True)
TR=getattr(cf,'TRIS',17500); X=P-P.mean(0); c0=P.mean(0); Bl=[Ball(cf.to(q)-c0,r*K,s) for q,r,s in getattr(cf,'FINE',())]; F=T
for q in Bl: X=q.go(X)
for i in range(6):
    if len(F)>TR*1.01: X,F=simplify(X.astype('f4'),F.astype('i4'),1-TR/len(F),agg=3 if i==0 else 7)
X=X.astype(float)
for q in Bl[::-1]: X=q.go(X,True)
X=X+c0; ok=a3(X,F)>1e-7; F=F[ok]; u=np.unique(F); X=X[u]; F=np.searchsorted(u,F); print('стало',len(F),'точек',len(X),'размер',np.ptp(X,axis=0).round(2),'%.0f с'%(time.time()-T0))
os.makedirs(D+'/../hq/hi',exist_ok=True); np.savez(f'{D}/../hq/hi/x{N}2_Body.npz',L=X.astype('f4'),F=F.astype('i4'),K=np.full(len(p),-1),V=p.astype('f4'),n=nn.astype('f4'),c=c.astype('f4'),m=m.astype('f4'))
