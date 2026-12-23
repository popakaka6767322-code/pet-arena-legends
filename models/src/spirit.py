# Лесной дух: парит над землёй. Маска из светлого дерева, тело из скрученных корней, внутри светится сердце, на плечах плащ из листьев
from sdf import *
def leaf(p,a,b,w,t,n,bend=0):   # лист: широкий посередине, острый с концов
    a,b,n=A(*a),A(*b),A(*n); L=np.linalg.norm(b-a); u=(b-a)/L; n=n-u*(n@u); n/=np.linalg.norm(n); s=np.cross(u,n); q=p-a; y=q@u; k=np.clip(y/L,0,1); x=q@s; m=q@n-bend*4*k*(1-k)+.35*np.abs(x)
    r=w*2.35*k**.65*(1-k)**.85+.012; return (np.sqrt(x*x+(m*w/t)**2+(y-k*L)**2)-r)*min(1,t/w)*.9
def near_(p,a,b,m): return np.all((p>np.minimum(a,b)-m)&(p<np.maximum(a,b)+m),axis=-1)
def leaves_(p,L):   # расстояние, доля длины и номер ближайшего листа
    d=np.full(p.shape[:-1],9.); t=np.zeros(d.shape); i=np.zeros(d.shape,int); x=np.zeros(d.shape)
    for j,it in enumerate(L):
        m=near_(p,A(*it[0]),A(*it[1]),it[2]+.25)
        if not m.any(): continue
        q=p[m]; e=leaf(q,*it); a,b=A(*it[0]),A(*it[1]); u=(b-a)/((b-a)@(b-a)); n=A(*it[4]); s=np.cross(b-a,n); s/=np.linalg.norm(s); k=e<d[m]; g=np.where(m)
        for F_,v in ((t,np.clip((q-a)@u,0,1)),(i,np.full(len(q),j)),(x,(q-a)@s)): F_[g]=np.where(k,v,F_[g])
        d[g]=np.minimum(d[g],e)
    return d,t,i,x
def strand(f,n): return [f(s) for s in np.linspace(0,1,n)]
def rope(p,d,pts,k):
    for a,b in zip(pts,pts[1:]): d=add(d,p,lambda q:cone(q,a[:3],b[:3],a[3],b[3]),np.minimum(a[:3],b[:3])-.12,np.maximum(a[:3],b[:3])+.12,k)
    return d
def axis(s): return A(0,.08+.12*s+.62*s**2.2,2.45-1.95*s)      # хвост из корней плавно уходит назад
TAILS=[strand(lambda s,i=i: (*(axis(s)+A(cos(i*1.257+3.6*s),sin(i*1.257+3.6*s),0)*(.27*(1-s)**.9+.02)),.13*(1-s)**.8+.02),12) for i in range(5)]
CAGE=[strand(lambda s,i=i: ((.17+.36*sin(np.pi*s)**.8)*1.12*cos(i*.898+.9*s-.2),(.17+.36*sin(np.pi*s)**.8)*sin(i*.898+.9*s-.2)+.04,2.35+1.3*s,.075+.03*abs(1-2*s)),8) for i in range(7)]
SH,EL,WR=(.66,.02,3.52),(1.14,.22,2.8),(1.27,-.32,2.24); PA=(1.29,-.45,2.1)
FN=[((1.17,-.56,2.0),(1.04,-.86,1.82),(1.0,-.98,1.42)),((1.29,-.58,1.98),(1.27,-.94,1.76),(1.26,-1.06,1.32)),((1.41,-.54,2.0),(1.5,-.86,1.8),(1.54,-.98,1.42)),((1.13,-.42,2.1),(.92,-.62,2.02),(.84,-.8,1.8))]
HORN=[[(.2,-.32,4.72,.13),(.5,-.1,5.1,.105),(.72,.16,5.55,.08),(.7,.28,6.05,.055),(.56,.26,6.5,.04)],[(.5,-.1,5.1,.08),(.86,-.22,5.32,.055),(1.1,-.24,5.72,.04)],[(.72,.16,5.55,.06),(1.05,.3,5.78,.04),(1.2,.34,6.18,.038)],[(.6,.03,5.3,.06),(.42,.2,5.7,.04),(.28,.2,6.05,.038)]]
def limb(p):
    d=chain(p,[(0,.02,3.55,.15),(.4,.04,3.6,.14),(*SH,.15)],.08); d=su(d,chain(p,[(*SH,.14),(*EL,.09),(1.2,-.02,2.52,.1),(*WR,.065)],.06),.05); d=su(d,ell(p,PA,(.13,.13,.1)),.05)
    for a,b,o in ((SH,EL,0),(EL,WR,1.5)): a,b=A(*a),A(*b); u=(b-a)/np.linalg.norm(b-a); s=np.cross(u,A(0,1,0)); s/=np.linalg.norm(s); v=np.cross(u,s); d=rope(p,d,strand(lambda k: (*(a+(b-a)*k+(s*cos(o+7*k)+v*sin(o+7*k))*(.13-.045*k-.02*o)),.045),8),.02)   # лоза вокруг руки
    for a,b,c in FN: d=su(d,chain(p,[(*a,.055),(*b,.05),(*c,.012)],.02),.04)
    return d
def horns(p):
    d=np.full(p.shape[:-1],9.)
    for L in HORN: d=rope(p,d,L,.05)
    return d
def body(p0):
    p=sym(p0); d=limb(p); d=np.minimum(d,horns(p)); d=su(d,chain(p,[(0,.02,3.55,.15),(0,-.12,3.95,.13),(0,-.25,4.3,.3)],.12),.08); d=su(d,ell(p,(0,-.22,4.42),(.36,.36,.46)),.08)
    for L in TAILS+CAGE: d=rope(p0,d,L,.035)
    d=su(d,ell(p,(0,.08,2.42),(.27,.25,.16)),.06); d=rope(p0,d,[(.3,.3,2.3,.05),(.42,.5,1.85,.035),(.36,.74,1.5,.01)],.03); d=rope(p0,d,[(-.25,-.12,2.2,.05),(-.36,-.18,1.75,.035),(-.28,-.05,1.35,.01)],.03)
    return d+.012*np.sin(p0[...,2]*9+7*noise(p0*3.2,4))*(d<.2)
def mask(p0):   # вырезанная маска: острый подбородок, скулы, гребень
    p=sym(p0); x,z=p[...,0],p[...,2]; y=p[...,1]-.56*x*x; q=np.stack([x,y,z],-1); s=poly2(x,z,[(0,5.12),(.2,4.98),(.46,4.98),(.5,4.62),(.43,4.18),(.24,3.72),(0,3.36)]); d=np.maximum(s,np.abs(y+.62-.12*(z-4.3)**2)-.075)*.9
    d=su(d,cone(q,(0,-.66,4.95),(0,-.78,4.1),.06,.075),.06); d=su(d,cone(q,(.06,-.72,4.52),(.44,-.62,4.78),.06,.05),.05); d=su(d,ell(q,(.27,-.66,4.12),(.13,.09,.09),(0,-25,0)),.06)
    d=np.maximum(d,-ell(q,(.23,-.7,4.42),(.17,.2,.075),(0,-26,0))); return np.maximum(d,-ell(q,(0,-.74,3.76),(.11,.12,.022)))
def poly2(x,y,P):
    d=np.full(x.shape,9.); s=np.ones(x.shape)
    P=P+[(-a,b) for a,b in P[-2:0:-1]]
    for (a,b),(c,e) in zip(P,P[1:]+P[:1]):
        w=(c-a,e-b); q=(x-a,y-b); t=np.clip((q[0]*w[0]+q[1]*w[1])/(w[0]**2+w[1]**2),0,1); d=np.minimum(d,np.hypot(q[0]-t*w[0],q[1]-t*w[1])); k=np.stack([y>=b,y<e,w[0]*q[1]>w[1]*q[0]]); s=np.where(k.all(0)|(~k).all(0),-s,s)
    return s*d
def mantle():
    g=np.random.RandomState(5); L=[]
    for j in range(7):      # плащ: ряды листьев на спине
        z=3.72-.33*j; r=.36+.045*j; n=8+(j>1)
        for a in np.linspace(-98+5*j,98-5*j,n)+(j%2)*9*(1 if j<6 else 0):
            a=radians(a); o=A(sin(a),cos(a),0); l=.82*g.uniform(.85,1.2); c=A(0,.16+.04*j,z)+o*A(r*1.35,r,0); L.append((c,c+o*l*(.34-.02*j)+A(g.uniform(-.06,.06),0,-l),.2*g.uniform(.85,1.15),.05,o+A(0,0,.35),.07))
    for s in (1,-1):        # наплечники
        for j,(x,z,m) in enumerate(((.98,3.5,4),(.78,3.62,5),(.5,3.72,5))):
            for a in np.linspace(-75,75,m): a=radians(a); o=A(s*cos(a),sin(a),0); c=A(s*x*.72,.02,z)+o*A(.1,.16,0); l=(.72-.06*j)*g.uniform(.88,1.15); L.append((c,c+o*l*.72+A(0,0,-l*.62),.19,.05,o*.6+A(0,0,.8),.08))
        for a,b in ((HORN[0][3],(.1,.35)),(HORN[1][2],(.3,.1)),(HORN[2][2],(.25,.2)),(HORN[0][2],(-.1,.45))): c=A(s*a[0],a[1],a[2]); L.append((c,c+A(s*b[0],.12,b[1])*1.15,.1,.035,A(.2*s,-1,.2),.03))
    for j,(y,r,n,l) in enumerate(((-.42,.3,9,.62),(-.22,.33,9,.74),(.0,.27,7,.78))):      # капюшон из листьев за маской
        for a in np.linspace(-138,138,n)+(j%2)*12: a=radians(a); o=A(sin(a),0,cos(a)); c=A(0,y,4.42)+o*A(r,0,r*1.35); k=l*g.uniform(.88,1.15); L.append((c,c+o*k*(.62-.1*j)+A(0,.62*k,-.12*k),.19,.05,o+A(0,-.45,0),.07))
    for z in (4.86,4.62,4.36):
        for x in (-.2,0,.2): L.append((A(x,.1-.3*abs(x),z),A(x*1.7,.42,z-.62*g.uniform(.9,1.15)),.18,.05,A(x*2,1,.3),.06))   # затылок
    return L
NCAPE=61   # первые листья: плащ, дальше наплечники, ветки и капюшон
LV=mantle()
def leaves(p): return leaves_(p,LV)[0]
ORB=[(2.95,1.28,(20,)),(2.1,1.18,(140,)),(3.7,1.3,(205,))]   # высота, радиус, угол: каждый кружит на своей кости
def loose_():
    g=np.random.RandomState(9); L=[]
    for z,r,(a0,) in ORB:
        for k,da in enumerate((0,24,46,170,192)): a=radians(a0+da); c=A(r*cos(a),r*sin(a)+.1,z+.13*sin(k*2.1)); u=A(-sin(a),cos(a),.35*sin(k*1.7)); L.append((c-u*.17,c+u*.17,.1,.035,A(cos(a),sin(a),.6*cos(k)),.03))
    return L
LO=loose_()
def loose(p): return leaves_(p,LO)[0]
WISP=[A(r*cos(radians(a+100)),r*sin(radians(a+100))+.1,z) for z,r,(a,) in ORB]; HEART=A(0,.0,3.0)
BUD=[(HORN[0][4],.075),(HORN[1][2],.07),(HORN[2][2],.07),(HORN[3][2],.065)]
def glow(p0):
    p=sym(p0); d=su(ell(p0,HEART,(.23,.21,.27)),cone(p0,HEART,HEART+A(0,0,.42),.13,.02),.08)
    for (x,y,z,_),r in BUD: d=np.minimum(d,ell(p,(x,y,z),(r,r,r*1.35)))
    for w in WISP: d=np.minimum(d,su(ell(p0,w,(.075,.075,.075)),cone(p0,w,w+A(0,0,.2),.045,.008),.03))
    return d
def eyes(p0): p=sym(p0); q=p.copy(); q[...,1]=q[...,1]-.56*q[...,0]**2; return ell(q,(.23,-.62,4.42),(.15,.07,.058),(0,-26,0))
MI,LT=C(90,240,206),C(222,255,244)
def cbody(p0):
    c,N,ao,cv=paintbase(body,p0,C(96,74,62),C(146,116,90),C(54,44,54),C(196,166,126),C(36,28,34),(10,10,2.6),.5,1.2); z=p0[...,2]
    c=mix(c,C(96,130,70),st(.5,.85,N[...,2]*.6+noise(p0*3,31)*.6)*.6); r=np.linalg.norm(p0-HEART,axis=-1); c=mix(c,MI,np.exp(-(np.clip(r-.25,0,9)/.2)**2)*.6*inside(np.linalg.norm(p0[...,:2]-A(0,.04),axis=-1)-.5,.1))
    k=cracks(p0*A(3,3,1.3),7); g=st(.05,.0,k)*np.clip(st(1.5,.6,z)+st(5.2,6.3,z)+st(1.75,1.4,z)*(np.abs(p0[...,0])>.75),0,1); return mix(c,MI,g*.85)
def cmask(p0):
    c,N,ao,cv=paintbase(mask,p0,C(224,208,178),C(246,236,212),C(168,146,122),C(255,250,232),C(98,74,60),(16,16,2.2),.26,1.2); p=sym(p0); x,y,z=p[...,0],p[...,1],p[...,2]
    c=mix(c,C(128,96,72),st(.045,.0,cracks(p0*A(2.2,2.2,1.1),12))*.6); c=mix(c,C(34,28,34),inside(ell(np.stack([x,y-.56*x*x,z],-1),(.23,-.7,4.42),(.185,.3,.088),(0,-26,0)),.02)*.92); c=mix(c,C(50,36,34),inside(ell(np.stack([x,y,z],-1),(0,-.74,3.76),(.13,.3,.035)),.012)*.9)
    f=y<-.35; d=np.where(f,stroke(x,z,[(.17,4.28,.2,3.98),(.29,4.3,.3,4.06),(.1,4.62,.0,4.8),(.0,4.8,.1,4.98),(.2,4.72,.13,4.86),(.36,4.82,.28,4.92)]),9); c=mix(c,MI,np.exp(-(d/.05)**2)*.6); c=mix(c,C(20,150,132),1-st(.016,.03,d)); return mix(c,C(150,255,228),1-st(.004,.014,d))
def cleaf(L,gold):
    def f(p0):
        sh=p0.shape[:-1]; q=p0.reshape(-1,3); d,t,i,x=leaves_(q,L); r=np.random.RandomState(3).uniform(size=(len(L),3))[i]; N=np.stack([leaves_(q+.02*A(*e),L)[0]-d for e in np.eye(3)],-1); N/=np.maximum(np.linalg.norm(N,axis=-1,keepdims=True),1e-6); ao=np.clip(1-(.16-leaves_(q+N*.16,L)[0]).clip(0)*3.2,0,1)
        k=np.clip(t+.55*(r[:,0]-.5)+gold,0,1); c=mix(mix(np.broadcast_to(C(26,74,62),q.shape).copy(),C(74,136,66),st(0,.45,k)),C(238,168,58),st(.5,1.0,k)); c=mix(c,C(206,84,40),st(.8,1.15,k+.3*r[:,1])*.7)
        c=c*(.82+.36*noise(q*9,3))[:,None]*(.8+.35*r[:,2])[:,None]; w=np.where(np.abs(x)<.4,np.abs(x),.4); c=mix(c,C(236,226,140),st(.02,.008,w)*.6); v=np.abs(((t*7+w*9)%1)-.5); c=mix(c,C(20,52,40),st(.07,.02,v)*.25)
        return (c*(.42+.58*ao)[:,None]).reshape(p0.shape)
    return f
def cglow(p0): d=np.minimum.reduce([np.linalg.norm(p0-w,axis=-1) for w in WISP+[HEART]]); return mix(np.broadcast_to(MI,p0.shape).copy(),LT,np.clip(st(.45,.12,np.abs(p0[...,2]-HEART[2]))*(np.linalg.norm(p0-HEART,axis=-1)<.6)*noise(p0*7,2)*1.5+st(.12,.05,d),0,1))
def ceyes(p0): p=sym(p0); return mix(np.broadcast_to(MI,p0.shape).copy(),LT,st(.13,.03,np.hypot(p[...,0]-.22,(p[...,2]-4.42)*2)))
PARTS=[('Body',body,(-1.75,-1.2,.35),(1.75,1.0,6.6),.03,8200,False,1024,cbody,.85,0),('Mask',mask,(-.6,-1.0,3.25),(.6,-.2,5.25),.02,1800,False,512,cmask,.55,0),('Leaves',leaves,(-1.9,-1.1,.6),(1.9,1.6,6.9),.024,7000,False,1024,cleaf(LV,0.),.7,0),
 ('Loose',loose,(-1.6,-1.5,1.7),(1.6,1.7,4.1),.018,900,False,256,cleaf(LO,.25),.7,.15),('Glow',glow,(-1.6,-1.6,1.9),(1.6,1.7,6.7),.022,1100,False,128,cglow,.3,1.),('Eyes',eyes,(-.45,-.85,4.2),(.45,-.45,4.65),.011,240,False,64,ceyes,.3,1.)]
