# Общие формы и краски. Z вверх, морда к -Y, 1 единица = 1 стад.
import numpy as np
from math import radians, cos, sin
A=lambda *v: np.array(v,float)
C=lambda *c: np.array(c,float)/255
def R(rot):
    x,y,z=map(radians,rot)
    X=np.array([[1,0,0],[0,cos(x),-sin(x)],[0,sin(x),cos(x)]]);Y=np.array([[cos(y),0,sin(y)],[0,1,0],[-sin(y),0,cos(y)]]);Z=np.array([[cos(z),-sin(z),0],[sin(z),cos(z),0],[0,0,1]])
    return Z@Y@X
def ell(p,c,r,rot=(0,0,0)):
    q=p-A(*c)
    if any(rot): q=q@R(rot)
    r=A(*r); k0=np.linalg.norm(q/r,axis=-1); k1=np.linalg.norm(q/r**2,axis=-1)
    return np.where(k1>1e-9,k0*(k0-1)/np.maximum(k1,1e-9),-r.min())
def cone(p,a,b,ra,rb):
    a,b=A(*a),A(*b);d=b-a;t=np.clip((p-a)@d/(d@d),0,1)
    return np.linalg.norm(p-a-t[...,None]*d,axis=-1)-(ra+(rb-ra)*t)
def su(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
def ss(a,b,k): return -su(-a,b,k)
def chain(p,pts,k=.12):
    d=None
    for a,b in zip(pts,pts[1:]):
        c=cone(p,a[:3],b[:3],a[3],b[3]); d=c if d is None else su(d,c,k)
    return d
def blade(p,a,b,w,t,n,tip=.02,bend=0):
    """Плоский острый клок от a к b: ширина w, толщина t, n: куда смотрит плоская сторона, bend: изгиб к n."""
    a,b,n=A(*a),A(*b),A(*n); L=np.linalg.norm(b-a); u=(b-a)/L; n=n-u*(n@u); n/=np.linalg.norm(n); s=np.cross(u,n)
    q=p-a; y=q@u; tt=np.clip(y/L,0,1); m=q@n-bend*tt*tt; x=q@s
    r=(w+(tip-w)*tt**1.25); return (np.sqrt(x*x+(m*w/t)**2+(y-tt*L)**2)-r)*min(1,t/w)*.9
def add(d,p,f,lo,hi,k):
    """Мягко добавляет деталь, считая её только в её окрестности."""
    m=np.all((p>A(*lo)-.45)&(p<A(*hi)+.45),axis=-1)
    if m.any(): d=d.copy(); d[m]=su(d[m],f(p[m]),k)
    return d
def spikes(d,p,items,k):
    for it in items:
        a,b,w=it[0],it[1],it[2]; lo=np.minimum(a,b)-w; hi=np.maximum(a,b)+w
        d=add(d,p,lambda q:blade(q,*it),lo,hi,k)
    return d
def sym(p0): p=p0.copy(); p[...,0]=np.abs(p[...,0]); return p
def st(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(c,col,m): return c+(np.asarray(col)-c)*m[...,None]
def inside(d,soft=.03): return 1-st(-soft,soft,d)
def h3(i,seed=0):
    i=i.astype(np.int64); n=(i[...,0]*73856093)^(i[...,1]*19349663)^(i[...,2]*83492791)^(seed*2654435761); n=(n^(n>>13))*1274126177&0x7fffffff; return ((n^(n>>16))&0xffff)/65535.
def noise(p,seed=0):
    i=np.floor(p); f=p-i; f=f*f*(3-2*f); o=0
    for x in (0,1):
        for y in (0,1):
            for z in (0,1): o=o+h3(i+A(x,y,z),seed)*np.where(x,f[...,0],1-f[...,0])*np.where(y,f[...,1],1-f[...,1])*np.where(z,f[...,2],1-f[...,2])
    return o
def cracks(p,seed=0):
    """Расстояние до границы ячеек: рисунок трещин."""
    i=np.floor(p); F1=np.full(p.shape[:-1],9.); F2=F1.copy()
    for x in (-1,0,1):
        for y in (-1,0,1):
            for z in (-1,0,1):
                c=i+A(x,y,z); q=c+np.stack([h3(c,seed+k) for k in (1,2,3)],-1); d=np.linalg.norm(p-q,axis=-1)
                F2=np.where(d<F1,F1,np.minimum(F2,d)); F1=np.minimum(F1,d)
    return F2-F1
def normal(f,q,e=.02): G=np.stack([f(q+e*np.eye(3)[i])-f(q-e*np.eye(3)[i]) for i in range(3)],-1); return G/np.maximum(np.linalg.norm(G,axis=-1,keepdims=True),1e-6)
def shade(f,q):
    """Нарисованный свет: затенение в складках и светлые кромки."""
    N=normal(f,q); o=0
    for h,w in [(.08,1.),(.2,.6),(.4,.35),(.7,.2)]: o=o+w*np.clip(h-f(q+N*h),0,None)
    e=.07; curv=sum(f(q+e*np.eye(3)[i]*s) for i in range(3) for s in (1,-1))/e
    return np.clip(1-o*1.1,0,1),np.clip(curv,-1.5,1.5),N
def paintbase(f,p0,base,top,under,edge,crease,grain=(9,2.2,5),amp=.44,cs=1.):
    """Общая покраска: верх светлее, низ темнее, мазки вдоль шкуры, светлые кромки, тени в складках."""
    sh=p0.shape[:-1]; p=sym(p0); ao,cv,N=shade(f,p0.reshape(-1,3)); ao,cv,N=ao.reshape(sh),cv.reshape(sh)*cs,N.reshape(p0.shape); g=A(*grain)
    c=np.broadcast_to(base,p.shape).copy(); c=mix(c,top,st(.1,.95,N[...,2])*.6); c=mix(c,under,st(.0,-.8,N[...,2])*.7)
    c=c*(1-amp/2+amp*(noise(p*g,3)*.6+noise(p*g*2.2,5)*.4))[...,None]*(.88+.24*noise(p*1.3,8))[...,None]
    c=mix(c,edge,st(.2,1.2,cv)*.7); c=mix(c,crease,st(-.2,-1.2,cv)*.55); return c*(1-(1-ao)[...,None]*A(.55,.62,.6)),N,ao,cv
def blades(p,items,k=.05):
    d=np.full(p.shape[:-1],9.)
    for it in items: d=su(d,blade(p,*it),k)
    return d
def along(p,items):
    """Доля пути от корня до кончика у ближайшего клока."""
    t=np.full(p.shape[:-1],9.); D=t.copy()
    for it in items:
        u=it[1]-it[0]; d=blade(p,*it); t=np.where(d<D,np.clip((p-it[0])@u/(u@u),0,1),t); D=np.minimum(D,d)
    return t
def tri(p,a,b,c,t):
    a,b,c=A(*a),A(*b),A(*c); n=np.cross(b-a,a-c); s=0; e=9e9
    for u,v in ((a,b),(b,c),(c,a)):
        w=v-u; q=p-u; s=s+np.sign(q@np.cross(w,n)); m=q-w*np.clip((q@w)/(w@w),0,1)[...,None]; e=np.minimum(e,(m*m).sum(-1))
    return np.sqrt(np.where(s<2,e,((p-a)@n)**2/(n@n)))-t
def fan(p,o,tips,t=.045,rib=.07,scallop=.8):
    """Перепонка на лучах с вырезанным краем."""
    d=np.full(p.shape[:-1],9.); o=A(*o); T=[A(*q) for q in tips]
    for q in T: d=su(d,cone(p,o,q,rib,.02),.03)
    for a,b in zip(T,T[1:]):
        m=o+((a+b)/2-o)*scallop; d=su(su(d,tri(p,o,a,m,t),.03),tri(p,o,m,b,t),.03)
    return d
def rock(p,c,r,seed,cuts=11,lo=.68,hi=.9):
    c,r=A(*c),A(*r); q=p-c; d=ell(p,c,r); g=np.random.RandomState(seed)
    for _ in range(cuts):
        n=g.normal(size=3); n/=np.linalg.norm(n); d=np.maximum(d,q@n-np.linalg.norm(r*n)*g.uniform(lo,hi))
    return d
def crystal(p,a,b,w,tip=.35):
    a,b=A(*a),A(*b); L=np.linalg.norm(b-a); u=(b-a)/L; s=np.cross(u,A(.3,.9,.2)); s/=np.linalg.norm(s); v=np.cross(u,s); q=p-a; y=q@u; x,z=q@s,q@v
    h=np.maximum.reduce([np.abs(x*cos(radians(k))+z*sin(radians(k))) for k in (0,60,120)]); return np.maximum(np.maximum(h-w,-y),(h-w*(L-y)/(L*tip))*.8)
def spline(P,n):
    P=A(*[list(q) for q in P]); P=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); o=[]
    for t in np.linspace(0,len(P)-3-1e-6,n):
        i=int(t); f=t-i; a,b,c,d=P[i:i+4]; o.append(.5*(2*b+(c-a)*f+(2*a-5*b+4*c-d)*f*f+(3*b-a-3*c+d)*f**3))
    return np.array(o)
def stroke(x,y,segs): # рисунок линиями на плоскости
    d=np.full(x.shape,9.)
    for a,b,c,e in segs:
        w=A(c-a,e-b); t=np.clip(((x-a)*w[0]+(y-b)*w[1])/max(w@w,1e-9),0,1); d=np.minimum(d,np.hypot(x-a-t*w[0],y-b-t*w[1]))
    return d
def ruff(rings,seed,L0,w,t=.14,back=.86,down=.32,n=7):
    """Клочья или перья кольцами вокруг шеи, концами назад."""
    out=[]; g=np.random.RandomState(seed)
    for j,(y,z,r) in enumerate(rings):
        for a in np.linspace(14,172,n+(j>1))+(j%2)*10:
            o=A(sin(radians(a)),0,cos(radians(a))); L=(L0+.17*j)*g.uniform(.85,1.2); a0=A(0,y,z)+o*r*.72; out.append((a0,a0+o*L*.4+A(0,back*L,-down*L),w+.03*j,t,o,.015,.1))
    return out
TOE=(-.27,-.09,.09,.27)
def paw(p,x,y,s=1.):
    d=ell(p,(x,y,.22),(.36*s,.46*s,.25))
    for dx in TOE: d=su(d,ell(p,(x+dx*s,y-.36*s+abs(dx)*.5,.17),(.105*s,.22,.16)),.035)
    return d
def claws(p,x,y,s=1.):
    d=np.full(p.shape[:-1],9.)
    for dx in TOE: q=y-.36*s+abs(dx)*.5; X=x+dx*s; d=np.minimum(d,su(cone(p,(X,q-.14,.2),(X,q-.3,.13),.062,.045),cone(p,(X,q-.3,.13),(X,q-.42,.025),.045,.01),.03))
    return d
def bolt(x,y,pts): return stroke(x,y,[(*a,*b) for a,b in zip(pts,pts[1:])])
