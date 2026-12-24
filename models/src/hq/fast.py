# Те же шум, ячейки и ленты, но собранные в машинный код: иначе лепка идёт минутами
import numpy as np,math
from numba import njit,prange
@njit(cache=True,inline='always')
def _h(x,y,z,seed):
    n=(np.int64(x)*73856093)^(np.int64(y)*19349663)^(np.int64(z)*83492791)^(np.int64(seed)*2654435761); n=((n^(n>>13))*1274126177)&0x7fffffff; return ((n^(n>>16))&0xffff)/65535.
@njit(cache=True,parallel=True,fastmath=True)
def _noise(p,seed):
    k=len(p); o=np.empty(k)
    for i in prange(k):
        a,b,c=math.floor(p[i,0]),math.floor(p[i,1]),math.floor(p[i,2]); f,g,h=p[i,0]-a,p[i,1]-b,p[i,2]-c; f=f*f*(3-2*f); g=g*g*(3-2*g); h=h*h*(3-2*h); s=0.
        for x in (0,1):
            for y in (0,1):
                for z in (0,1): s+=_h(a+x,b+y,c+z,seed)*(f if x else 1-f)*(g if y else 1-g)*(h if z else 1-h)
        o[i]=s
    return o
def noise(p,seed=0): p=np.asarray(p,float); return _noise(np.ascontiguousarray(p.reshape(-1,3)),int(seed)).reshape(p.shape[:-1])
@njit(cache=True,parallel=True,fastmath=True)
def _cell(p,seed):
    k=len(p); A_=np.empty(k); B_=np.empty(k); C_=np.empty(k)
    for i in prange(k):
        a,b,c=math.floor(p[i,0]),math.floor(p[i,1]),math.floor(p[i,2]); f=9.; g=9.; r=0.
        for x in (-1,0,1):
            for y in (-1,0,1):
                for z in (-1,0,1):
                    u,v,w=a+x,b+y,c+z; d=math.sqrt((p[i,0]-u-_h(u,v,w,seed+1))**2+(p[i,1]-v-_h(u,v,w,seed+2))**2+(p[i,2]-w-_h(u,v,w,seed+3))**2)
                    if d<f: g=f; f=d; r=_h(u,v,w,seed+9)
                    elif d<g: g=d
        A_[i]=f; B_[i]=g; C_[i]=r
    return A_,B_,C_
def cell(p,seed): a,b,c=_cell(np.ascontiguousarray(p.reshape(-1,3).astype(float)),int(seed)); return (b-a).reshape(p.shape[:-1]),c.reshape(p.shape[:-1])
def dots(p,seed): a,b,c=_cell(np.ascontiguousarray(p.reshape(-1,3).astype(float)),int(seed)); return a.reshape(p.shape[:-1]),c.reshape(p.shape[:-1])
def cracks(p,seed=0): return cell(p,seed)[0]
@njit(cache=True,inline='always')
def _out(o,t):
    if o==0: a=min(max(min((t+.12)*5,1.),0.),1.)**.5; return a*max(1-t**2.2,0.)**.9
    if o==1: b=min(max((t-.32)/.68,0.),1.); return min(max(t*3.2+.25,0.),1.)*math.sqrt(max(1-b**1.7,0.))
    if o==2: return min(max(.35+t*2.6,0.),1.)*min(max((1-t)/.16+.12,0.),1.)**.55
    if o==3: return 1.
    return 1-.93*t**1.2
@njit(cache=True,parallel=True,fastmath=True)
def _strips(p,P,N,L,off,wd,Th,ot,lo,hi,k,want):
    n=len(p); m=len(off)-1; D=np.full(n,9.); T=np.zeros(n); X=np.zeros(n); I=np.zeros(n,np.int64)
    for i in prange(n):
        q0,q1,q2=p[i,0],p[i,1],p[i,2]; d=9.; near=9.
        for s in range(m):
            if q0<lo[s,0]-.12 or q1<lo[s,1]-.12 or q2<lo[s,2]-.12 or q0>hi[s,0]+.12 or q1>hi[s,1]+.12 or q2>hi[s,2]+.12: continue
            best=9e9; dd=9.; tt=0.; xx=0.
            for j in range(off[s],off[s+1]-1):
                ux,uy,uz=P[j+1,0]-P[j,0],P[j+1,1]-P[j,1],P[j+1,2]-P[j,2]; l2=ux*ux+uy*uy+uz*uz; ax,ay,az=q0-P[j,0],q1-P[j,1],q2-P[j,2]; c=min(max((ax*ux+ay*uy+az*uz)/l2,0.),1.); rx,ry,rz=ax-c*ux,ay-c*uy,az-c*uz; e=rx*rx+ry*ry+rz*rz
                if e>=best: continue
                best=e; l=math.sqrt(l2); ux/=l; uy/=l; uz/=l; nx=N[j,0]*(1-c)+N[j+1,0]*c; ny=N[j,1]*(1-c)+N[j+1,1]*c; nz=N[j,2]*(1-c)+N[j+1,2]*c; a=nx*ux+ny*uy+nz*uz; nx-=a*ux; ny-=a*uy; nz-=a*uz; a=max(math.sqrt(nx*nx+ny*ny+nz*nz),1e-9); nx/=a; ny/=a; nz/=a
                sx,sy,sz=uy*nz-uz*ny,uz*nx-ux*nz,ux*ny-uy*nx; g=L[j]+(L[j+1]-L[j])*c; w=max(wd[s]*_out(ot[s],g),.004); x=rx*sx+ry*sy+rz*sz; h=rx*nx+ry*ny+rz*nz; y=rx*ux+ry*uy+rz*uz; v=min(max(abs(x)/w,0.),1.); th=min(Th[s]*(1-.55*v*v)*(1-.45*g),w); dd=math.sqrt(max(abs(x)-(w-th),0.)**2+h*h+y*y)-th; tt=g; xx=x/w
            if want and dd<near: near=dd; T[i]=tt; X[i]=xx; I[i]=s
            if k>0: h=min(max(.5+.5*(dd-d)/k,0.),1.); d=dd+(d-dd)*h-k*h*(1-h)
            elif dd<d: d=dd
        D[i]=near if want else d
    return D,T,X,I
ON=dict(lock=0,leaf=1,feather=2,band=3,horn=4); _pk={}
def packed(items):
    k=id(items[0]),len(items),id(items[-1])
    if k not in _pk:
        n=[len(s['P']) for s in items]; L=[]
        for s in items: q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(s['P'],axis=0),axis=1))]; L.append(q/q[-1])
        _pk[k]=(np.concatenate([s['P'] for s in items]).astype(float),np.concatenate([np.array(s['n']) for s in items]).astype(float),np.concatenate(L),np.r_[0,np.cumsum(n)].astype(np.int64),np.array([s['w'] for s in items],float),np.array([s['T'] for s in items],float),np.array([ON[s['o']] for s in items],np.int64),np.array([s['lo'] for s in items],float),np.array([s['hi'] for s in items],float),items)
    return _pk[k][:-1]
def ribbons(p0,items,k=.02): return _strips(np.ascontiguousarray(p0.reshape(-1,3).astype(float)),*packed(items),float(k),False)[0].reshape(p0.shape[:-1])
def nearest(p,items): return _strips(np.ascontiguousarray(p.astype(float)),*packed(items),0.,True)

# --- прямая сетка лент: без упрощения, у каждого пера и листа свои чистые края
_BASE=dict(lock=(0,.12,.35,.6,.82,1),leaf=(0,.2,.45,.7,.88,1),feather=(0,.2,.5,.8,.93,1),band=(0,.25,.5,.75,1),horn=(0,.25,.5,.75,1))
def stations(o,seg):
    t=list(_BASE[o])
    while len(t)<seg+1: g=np.diff(t); k=int(np.argmax(g)); t.insert(k+1,(t[k]+t[k+1])/2)
    return np.array(t)
def _at(s,t):
    P=s['P']; q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; q=q/q[-1]; f=lambda a: np.stack([np.interp(t,q,a[:,k]) for k in range(3)],1); D=np.gradient(P,q,axis=0); u=f(D); u/=np.maximum(np.linalg.norm(u,axis=1,keepdims=True),1e-9)
    n=f(np.array(s['n'],float)); n-=u*(n*u).sum(1,keepdims=True); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); w=np.maximum(np.array([s['w']*_out(ON[s['o']],float(x)) for x in t]),.004); return f(P),n,np.cross(u,n),w
def lowstrips(items,seg=5):   # -> точки, треугольники, код листа (2*лента+изнанка) на точку и на треугольник
    V=[];F=[];S=[];O=[];k=0
    for i,s in enumerate(items):
        t=stations(s['o'],s.get('seg',seg)); P,n,x,w=_at(s,t); th=np.minimum(s['T']*(1-.45*t),w); tip=w[-1]<.3*s['w']; m=len(t)
        for side in (0,1):
            q=1-2*side; G=np.stack([P-x*w[:,None],P+n*(th*q)[:,None],P+x*w[:,None]],1); a=[]
            for j in range(m-1-tip):
                for b in (0,1): A,B,C_,D=3*j+b,3*j+b+1,3*j+b+3,3*j+b+4; a+=[(A,B,D),(A,D,C_)] if b==0 else [(A,B,C_),(B,D,C_)]
            G=G.reshape(-1,3)
            if tip: j=m-2; G=np.r_[G[:3*(m-1)],[P[-1]]]; a+=[(3*j,3*j+1,3*m-3),(3*j+1,3*j+2,3*m-3)]
            a=np.array(a); a=a if side==0 else a[:,::-1]; V.append(G); F.append(a+k); k+=len(G); S.append(np.full(len(G),2*i+side)); O.append(np.full(len(a),2*i+side))
    return np.concatenate(V),np.concatenate(F),np.concatenate(S),np.concatenate(O)
def histrips(items,h):   # то же подробно: замкнутая оболочка, плюс место каждой точки на ленте
    V=[];F=[];S=[];T_=[];X=[];k=0
    for i,s in enumerate(items):
        L=np.linalg.norm(np.diff(s['P'],axis=0),axis=1).sum(); m=max(int(L/h),8); b=max(int(2*s['w']/h),6); t=np.linspace(0,1,m+1)**.93; v=-np.cos(np.linspace(0,np.pi,b+1)); v=v*.6+np.linspace(-1,1,b+1)*.4; P,n,x,w=_at(s,t); r=np.r_[v,v[1:-1][::-1]]; q=np.r_[np.ones(b+1),-np.ones(b-1)]; R=len(r)
        th=np.minimum(s['T']*(1-.45*t),w)[:,None]*(1-.45*r**2)*np.sqrt(np.maximum(1-r**6,0)); V.append((P[:,None]+x[:,None]*(w[:,None]*r)[...,None]+n[:,None]*(th*q)[...,None]).reshape(-1,3))
        a=(np.arange(m)[:,None]*R+np.arange(R)).ravel(); c=(np.arange(m)[:,None]*R+(np.arange(R)+1)%R).ravel(); F.append(np.r_[np.c_[a,c,c+R],np.c_[a,c+R,a+R]]+k); S.append(np.tile(2*i+(q<0),m+1)); T_.append(np.repeat(t,R)); X.append(np.tile(r,m+1)); k+=R*(m+1)
    return [np.concatenate(q) for q in (V,F,S,T_,X)]
