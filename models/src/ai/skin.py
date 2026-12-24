# skin.py: какие точки за какой костью идут. Считаем расстояние до кости ВНУТРИ тела по кубикам, поэтому лапа не тянет живот, а рука бок
import time; from aikit import *; from scipy import ndimage as nd; from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import dijkstra; from scipy.spatial import cKDTree
from concurrent.futures import ThreadPoolExecutor
import numba as nb
@nb.njit(parallel=True,fastmath=True,cache=True)
def spread(M,N,s2,dv):   # растекание весов по кубикам: каждый кубик участвует, пока не набрал свою ширину сгиба
    n,k=M.shape; R=M.copy(); v=np.float32(0); top=s2.max()
    while v<top:
        for i in nb.prange(n):
            if s2[i]<=v: R[i]=M[i]; continue
            c=0; a=np.zeros(k,np.float32)
            for j in range(6):
                q=N[i,j]
                if q>=0: a+=M[q]; c+=1
            R[i]=np.float32(.5)*M[i]+np.float32(.5)/max(c,1)*a
        M,R=R,M; v+=dv
    return M
def voxel_weights(cloud,V,names,seg,soft=.5,res=150,bias={},own=None,sharp=()):
    """cloud: густые точки поверхности; seg: {кость: [(начало, конец), ...]}; soft: ширина сгиба в долях толщины конечности; own(p, имена, номер) -> поправленный номер кости; sharp: кости с резкой границей."""
    T=time.time(); lo=cloud.min(0); h=np.ptp(cloud,axis=0).max()/res; lo=lo-2.5*h; q=np.floor((cloud-lo)/h).astype(int); S=np.zeros(q.max(0)+4,bool); S[tuple(q.T)]=True
    lab,_=nd.label(~S); S=lab!=lab[0,0,0]; X=np.argwhere(S); C=lo+(X+.5)*h; n=len(X); id_=np.full(S.shape,-1); id_[S]=np.arange(n); ed=nd.distance_transform_edt(S)*h; E=[];L=[]
    for d in [(i,j,k) for i in (-1,0,1) for j in (-1,0,1) for k in (-1,0,1) if (i,j,k)>(0,0,0)]: t=id_[tuple((X+d).T)]; k=t>=0; E.append(np.c_[np.nonzero(k)[0],t[k]]); L.append(np.full(k.sum(),h*np.linalg.norm(d)))
    E,L=np.concatenate(E),np.concatenate(L); G=coo_matrix((np.r_[L,L],(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(n,n)).tocsr(); tree=cKDTree(C)
    def one(b):
        P=np.concatenate([np.linspace(a,c,max(2,int(np.linalg.norm(np.subtract(c,a))/h*2))) for a,c in seg[b]]); d,i=tree.query(P); i=np.unique(i[d<=max(d.min()+h,2*h)]); return dijkstra(G,directed=False,indices=i,min_only=True)+bias.get(b,bias.get(b[:-1],0)),np.median(ed[tuple(X[i].T)])
    with ThreadPoolExecutor(4) as p: R=list(p.map(one,names))
    Q=np.stack([r[0] for r in R],1); rad=np.array([r[1] for r in R]); k=Q.argmin(1); bad=~np.isfinite(Q.min(1))
    if bad.any(): k[bad]=k[~bad][cKDTree(C[~bad]).query(C[bad])[1]]
    if own is not None: k=own(C,names,k)
    M=np.zeros((n,len(names)),'f4'); M[np.arange(n),k]=1; six=np.isclose(L,h); a=E[six]; J=coo_matrix((np.ones(2*len(a),'f4'),(np.r_[a[:,0],a[:,1]],np.r_[a[:,1],a[:,0]])),(n,n)).tocsr(); dg=np.maximum(np.asarray(J.sum(1)),1)
    sg=np.clip(np.array([soft.get(b,soft.get(b[:-1],.5)) if isinstance(soft,dict) else soft for b in names])*rad,1.1*h,14*h); sg[[i for i,b in enumerate(names) if b in sharp or b[:-1] in sharp]]=.6*h; s=M@sg.astype('f4')
    for _ in range(12): s=.5*s+.5*(J@s)/dg[:,0]
    nb_=np.full((n,6),-1,np.int32); o=0
    for d in ((0,0,1),(0,1,0),(1,0,0),(0,0,-1),(0,-1,0),(-1,0,0)): nb_[:,o]=id_[tuple((X+d).T)]; o+=1
    M=spread(M,nb_,(s**2).astype('f4'),np.float32(h*h/6))
    d,i=tree.query(V,k=6); w=1/np.maximum(d,h*.3)**2; W=(M[i]*w[...,None]).sum(1); print('веса: кубиков',n,'шаг %.3f'%h,'радиусы',dict(zip(names,rad.round(2))),'%.0f с'%(time.time()-T)); return W/W.sum(1,keepdims=True)
