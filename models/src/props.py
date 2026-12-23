# Постройки и природа. Каждая: список (форма, цвет, низ, верх, шаг сетки, треугольники, угловатая, светится)
from sdf import *
def box(p,c,h,rot=(0,0,0),r=.04):
    q=p-A(*c)
    if any(rot): q=q@R(rot)
    q=np.abs(q)-A(*h)+r; return np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-r
def cyl(p,c,r,h,r2=None,n=0,r0=.04):   # стоит на c, n: число граней
    q=p-A(*c); a=np.hypot(q[...,0],q[...,1])
    if n: t=np.arctan2(q[...,1],q[...,0]); w=2*np.pi/n; a=a*np.cos((t+w/2)%w-w/2)
    k=np.clip(q[...,2]/h,0,1); R_=r+((r if r2 is None else r2)-r)*k; return np.maximum(a-R_,np.abs(q[...,2]-h/2)-h/2)
def mins(*L): return np.minimum.reduce(L)
def flat_(col): return lambda p: np.broadcast_to(C(*col),p.shape).copy()
def paint(f,base,top,under,edge,crease,grain,moss=0,k=1.,amp=.4):
    def g(p):
        sh=p.shape[:-1]; q=p.reshape(-1,3)/k; F=lambda x: f(x*k)/k; ao,cv,N=shade(F,q); c=np.broadcast_to(C(*base),q.shape).copy()
        c=mix(c,C(*top),st(.1,.95,N[:,2])*.6); c=mix(c,C(*under),st(0,-.8,N[:,2])*.7); G=A(*grain); c=c*(1-amp/2+amp*(noise(q*G,3)*.6+noise(q*G*2.2,5)*.4))[:,None]*(.86+.28*noise(q*1.3,8))[:,None]
        c=mix(c,C(*edge),st(.2,1.2,cv)*.6); c=mix(c,C(*crease),st(-.2,-1.2,cv)*.5)
        if moss: m=st(.35,.75,N[:,2]+.5*(noise(q*2.1,31)-.45))*moss; c=mix(c,C(98,140,62)*(.8+.5*noise(q*5,4))[:,None],m)
        return (c*(1-(1-ao)[:,None]*A(.55,.62,.6))).reshape(*sh,3)
    return g
STONE=((132,128,130),(176,170,162),(84,82,94),(214,208,196),(56,54,64),(2.5,2.5,2.5)); WOOD=((124,84,54),(164,118,76),(78,52,42),(206,160,108),(50,34,30),(7,7,1.6)); BARK=((108,78,58),(146,112,80),(70,50,46),(178,144,106),(44,32,32),(6,6,1.4))
def leafy(col,seed,k):   # листва: светлая сверху, тёмная снизу
    a,b,c=[C(*x) for x in col]
    def make(f,zlo,zhi):
        def g(p):
            q=p.reshape(-1,3); e=.12*k; N=np.stack([f(q+e*np.eye(3)[i])-f(q-e*np.eye(3)[i]) for i in range(3)],-1); N/=np.maximum(np.linalg.norm(N,axis=-1,keepdims=True),1e-6)
            t=np.clip(.45*st(zlo,zhi,q[:,2])+.45*st(-.5,1,N[:,2])+.35*(noise(q/k*2.2,seed)-.5)+.1,0,1); o=np.clip(.9*k-f(q+N*.9*k),0,None)/k; r=mix(mix(np.broadcast_to(a,q.shape).copy(),b,st(0,.55,t)),c,st(.55,1,t)); return (r*np.clip(1-.6*o,.35,1)[:,None]).reshape(p.shape)
        return g
    return make
def clump(p,L,seed,amp,fr):   # пышные комья с неровным краем
    d=np.full(p.shape[:-1],9.)
    for c,r in L: d=su(d,ell(p,c,r),.35)
    n=noise(p*fr,seed)*.6+noise(p*fr*2.1,seed+1)*.4; return (d-amp*(n-.35)*2)*.75
def roots(p,r,h,n,seed,spread=1.9):
    g=np.random.RandomState(seed); d=np.full(p.shape[:-1],9.)
    for i in range(n): a=i*2*np.pi/n+g.uniform(-.3,.3); s=spread*g.uniform(.8,1.2); d=su(d,chain(p,[(0,0,h,r),(cos(a)*r*1.1,sin(a)*r*1.1,h*.35,r*.42),(cos(a)*r*s*1.6,sin(a)*r*s*1.6,-.2,r*.12)],.2),.25)
    return d
ALL={}
def prop(name,parts,area=6.,most=14): ALL[name]=(parts,area,most)
# деревья
def oakw(p): d=roots(p,.95,1.6,6,2); d=su(d,chain(p,[(0,0,.4,1.0),(.25,.1,3.2,.78),(-.1,.2,6.2,.66),(.3,0,9,.5)],.3),.3); return su(d,mins(chain(p,[(0,.15,5.4,.5),(2.2,.6,7.6,.36),(3.4,.8,9.4,.2)]),chain(p,[(0,.2,6,.45),(-2,-.8,8,.3),(-3.2,-1.2,9.6,.2)]),chain(p,[(.1,.1,6.4,.4),(.4,2,8.6,.25)])),.25)
OAK=[((0,0,12.6),(3.4,3.2,2.5)),((3.4,.8,10.8),(2.6,2.4,1.9)),((-3.3,-1.0,10.9),(2.7,2.5,2.0)),((.5,2.9,10.9),(2.6,2.3,1.8)),((.8,-2.8,11),(2.4,2.1,1.8)),((-1.8,1.8,12.6),(2.1,2,1.6)),((1.9,-.8,13.6),(1.9,1.8,1.5))]
oakl=lambda p: clump(p,OAK,3,.55,1.05); GREEN=((30,84,58),(86,150,62),(196,210,96))
prop('Oak',[(oakw,paint(oakw,*BARK,moss=.5,k=1.5),(-4.6,-4,-.3),(4.6,4,10),.16,900,False,0),(oakl,leafy(GREEN,3,1.6)(oakl,8.5,15),(-7,-6,8),(7,6.2,16.5),.24,1500,False,0)])
def pinew(p): return su(roots(p,.6,1.2,5,4),cone(p,(0,0,0),(0,0,15),.6,.1),.3)
def pinel(p):
    d=np.full(p.shape[:-1],9.); t=np.arctan2(p[...,1],p[...,0]); a=np.hypot(p[...,0],p[...,1])
    for i,(z,r,h) in enumerate([(3.0,3.5,4.2),(5.6,2.9,3.9),(8.0,2.3,3.6),(10.2,1.7,3.2),(12.3,1.1,3.0)]):
        k=np.clip((p[...,2]-z)/h,0,1); rr=r*(1-k)**1.1*(1+.16*np.cos(t*9+i*1.7)+.09*np.cos(t*5-i)); q=np.maximum(a-rr,(z+.75*(a/r)**2*-1+.35-p[...,2])); d=np.minimum(d,np.maximum(q,p[...,2]-z-h)*.6)
    return d
prop('Pine',[(pinew,paint(pinew,*BARK,k=1.5),(-2.2,-2.2,-.3),(2.2,2.2,4.6),.13,400,False,0),(pinel,leafy(((22,66,62),(52,122,78),(150,190,110)),5,1.4)(pinel,2.5,15),(-4.6,-4.6,1.8),(4.6,4.6,15.6),.2,1500,False,0)])
def dead(p):
    d=roots(p,.8,1.6,6,7,2.2); d=su(d,chain(p,[(0,0,.4,.85),(-.5,.1,2.8,.68),(.3,.2,5.2,.5),(1.0,0,7.6,.34),(.7,-.3,9.8,.12)],.3),.3)
    for L in ([(-.2,.1,4,.42),(-2.0,.4,5.6,.28),(-2.6,.2,7.6,.16),(-3.8,.4,8.8,.05)],[(-2.0,.4,5.6,.2),(-3.5,.9,5.9,.12),(-4.4,.8,6.9,.04)],[(.5,.2,5.8,.34),(2.4,-.6,6.9,.22),(3.0,-.8,8.6,.12),(4.0,-1.2,9.6,.04)],[(2.4,-.6,6.9,.16),(3.8,-.2,7.0,.1),(4.6,0,7.9,.03)],[(.6,.2,6.6,.25),(.5,1.9,8.0,.14),(.9,2.8,9.4,.04)]): d=su(d,chain(p,L,.1),.12)
    return d
GR=[((1.2,-.9,-.2),(1.7,-1.6,2.1),.34),((1.6,-.4,-.2),(2.5,-.7,1.2),.24),((-1.3,-.7,-.2),(-1.9,-1.1,1.5),.28)]
gcr=lambda p: mins(*[crystal(p,*q) for q in GR])
prop('DeadTree',[(dead,paint(dead,(74,62,82),(110,96,120),(44,36,60),(150,132,160),(30,24,42),(6,6,1.4),k=1.4),(-4.8,-2.6,-.3),(4.9,3.2,10.1),.13,1700,False,0),(gcr,flat_((176,96,255)),(-2.4,-2,-.3),(2.8,0,2.4),.07,220,True,1)])
# камни
def rocks1(p): return mins(rock(p,(0,0,1.0),(2.2,1.8,1.7),3),rock(p,(1.9,-.6,.5),(1.1,1.0,.9),5),rock(p,(-1.6,.9,.4),(.9,1.0,.8),6))
def rocks2(p): return mins(rock(p,(0,0,3.0),(2.6,2.2,4.0),11,14),rock(p,(2.2,.5,1.4),(1.6,1.5,2.2),12),rock(p,(-1.9,-.8,1.0),(1.5,1.4,1.7),13))
prop('Rocks',[(rocks1,paint(rocks1,*STONE,moss=.8),(-3.2,-2.4,-.3),(3.4,2.6,3.2),.1,500,True,0)]); prop('Crag',[(rocks2,paint(rocks2,*STONE,moss=.7,k=1.6),(-4,-3,-.4),(4.2,2.8,7.4),.15,700,True,0)])
def menh(p): return np.maximum(rock(p,(0,0,3.4),(1.25,.72,4.4),21,16,.72,.92),-p[...,2]-.4)
def rune(p,pts,y0=-1.2,w=.085): return np.maximum(stroke(p[...,0],p[...,2],pts)-w,np.abs(p[...,1]-y0)-.75)
RUN=[(0,2.2,0,5.4),(0,5.4,.5,4.8),(0,5.4,-.5,4.8),(-.5,3.4,.5,3.9),(-.5,2.7,.5,3.2)]
menr=lambda p: np.maximum(rune(p,RUN,-.6),menh(p)-.05); prop('RuneStone',[(menh,paint(menh,*STONE,moss=.8),(-1.5,-1,-.4),(1.5,1,7.6),.09,500,True,0),(menr,flat_((110,240,200)),(-.7,-1.3,2),(.7,.0,5.7),.045,320,False,1)])
# растения
SH_=[((0,0),1.5,.62),((.95,.3),1.0,.45),((-.8,.5),.8,.4),((.25,-.85),.62,.34),((-.55,-.6),.45,.26)]
def shst(p): return mins(*[cone(p,(x*.7,y*.7,-.2),(x,y,h),.12*r/.4+.03,.08*r/.4+.02) for (x,y),h,r in SH_])
def shcap(p): return mins(*[np.maximum(ell(p,(x,y,h-.05),(r,r,r*.75)),h-.08-p[...,2]) for (x,y),h,r in SH_])
prop('Mushrooms',[(shst,paint(shst,(226,214,196),(250,240,220),(150,140,150),(255,250,240),(110,100,110),(6,6,2)),(-1.4,-1.4,-.2),(1.6,1.2,1.6),.05,320,False,0),(shcap,flat_((96,226,214)),(-1.6,-1.4,0),(1.7,1.2,2.2),.05,420,False,1)],area=1.)
def bush(p): return clump(p,[((0,0,.8),(1.3,1.2,.95)),((1.1,.3,.6),(.9,.8,.7)),((-1.0,-.2,.6),(.9,.9,.7))],9,.25,2.1)
prop('Bush',[(bush,leafy(GREEN,9,.6)(bush,0,1.8),(-2.4,-1.8,-.2),(2.4,1.8,2.2),.1,420,False,0)],area=3.)
def fern(p):
    d=np.full(p.shape[:-1],9.)
    for i in range(9): a=i*.698+.2*(i%3); L=1.5+.3*(i%2); d=np.minimum(d,blade(p,(cos(a)*.1,sin(a)*.1,0),(cos(a)*L,sin(a)*L,1.1+.35*(i%3)),.24,.07,(-cos(a)*.6,-sin(a)*.6,1),.02,-.45))
    return d
def cfern(p): r=np.hypot(p[...,0],p[...,1]); return mix(mix(np.broadcast_to(C(34,92,58),p.shape).copy(),C(96,168,72),st(.2,1.1,r)),C(206,224,120),st(1.1,1.8,r))
prop('Fern',[(fern,cfern,(-2,-2,-.1),(2,2,2),.055,520,False,0)],area=1.)
FL=[((.0,.0,1.0),0),((.55,.2,.8),1),((-.5,.35,.9),2),((.2,-.6,.7),1),((-.45,-.45,.75),0)]
def flst(p): return mins(*[cone(p,(x*.5,y*.5,-.1),(x,y,z),.045,.035) for (x,y,z),_ in FL],*[blade(p,(x*.5,y*.5,0),(x*1.6+.1,y*1.5,.45),.1,.04,(0,0,1)) for (x,y,z),_ in FL])
def flhd(p):
    d=np.full(p.shape[:-1],9.)
    for (x,y,z),_ in FL:
        for i in range(5): a=i*1.257; d=np.minimum(d,ell(p,(x+.15*cos(a),y+.15*sin(a),z+.03),(.13,.13,.06)))
        d=np.minimum(d,ell(p,(x,y,z+.05),(.08,.08,.07)))
    return d
def cfl(p):
    D=np.stack([np.linalg.norm(p-A(*c),axis=-1) for c,_ in FL],-1); k=A(*[k for _,k in FL])[D.argmin(-1)].astype(int); c=np.stack([C(255,120,150),C(250,240,250),C(150,130,255)])[k]; return mix(c,C(255,214,90),st(.1,.06,D.min(-1)))
prop('Flowers',[(flst,flat_((72,140,70)),(-1.1,-1,-.1),(1.1,.9,1.1),.035,300,False,0),(flhd,cfl,(-.9,-.9,.6),(.9,.7,1.2),.03,420,False,0)],area=.4)
# лагерь гоблинов
def tent(p):
    q=sym(p); a=np.hypot(p[...,0],p[...,1]*.92); z=p[...,2]; t=np.arctan2(p[...,1],p[...,0]); r=3.1*(1-z/5.2)*(1+.05*np.cos(7*t))+.05; s=np.abs(a-r)*.8-.09; s=np.maximum(s,np.maximum(-z,z-4.7)); door=np.maximum(q[...,0]-.95*(1-z/4),np.maximum(p[...,1],z-3.0)); return np.maximum(s,-door)
def poles(p): return mins(*[cone(p,(3.35*cos(a),3.35*sin(a)*1.05,-.2),(-1.0*cos(a),-1.0*sin(a),6.6),.13,.08) for a in (.5,1.57,2.64,3.67,5.75)])
def tskull(p): q=sym(p); d=su(ell(p,(0,-2.1,3.6),(.42,.36,.4)),ell(p,(0,-2.3,3.25),(.24,.24,.24)),.1); d=np.maximum(d,-ell(q,(.17,-2.42,3.58),(.12,.18,.12))); return su(d,chain(q,[(.35,-2.05,3.8,.13),(.85,-2.1,4.0,.1),(1.05,-2.25,4.5,.02)],.05),.06)
def ctent(p): c=paint(tent,(150,104,70),(186,138,92),(96,62,50),(216,172,120),(60,40,36),(3,3,1),k=1.3)(p); t=np.arctan2(p[...,1],p[...,0]); m=(np.abs(((t*2.4+noise(p*1.1,3)*1.4)%1)-.5)<.13)*(noise(p*1.4,8)>.4); return mix(c,C(150,52,44),m*.75*st(.4,.7,p[...,2]))
prop('Tent',[(tent,ctent,(-3.6,-3.8,-.1),(3.6,3.8,5.0),.1,1300,False,0),(poles,paint(poles,*WOOD),(-3.7,-3.8,-.2),(3.7,3.9,6.8),.08,340,False,0),(tskull,paint(tskull,(224,212,186),(246,238,214),(150,132,116),(255,250,236),(96,78,66),(9,9,9)),(-1.3,-2.8,2.8),(1.3,-1.6,4.7),.05,420,False,0)],area=4.)
def fireb(p): return mins(*[rock(p,(1.25*cos(a),1.25*sin(a),.2),(.42,.38,.36),i+40,7) for i,a in enumerate(np.linspace(0,5.6,8))],*[cone(p,(.95*cos(a),.95*sin(a),.1),(-.35*cos(a),-.35*sin(a),.75),.17,.13) for a in (.3,1.6,2.8,4.1,5.2)])
def cfireb(p): r=np.hypot(p[...,0],p[...,1]); return mix(paint(fireb,*STONE)(p),paint(fireb,*WOOD)(p)*(.35+.5*st(.2,.9,r))[...,None],(r<.98).astype(float))
def flame(p): return su(su(cone(p,(0,0,.45),(.1,0,2.3),.55,.03),cone(p,(.3,.2,.4),(.55,.3,1.6),.3,.02),.2),cone(p,(-.3,-.1,.4),(-.5,-.15,1.8),.32,.02),.2)
prop('Campfire',[(fireb,cfireb,(-1.8,-1.8,-.1),(1.8,1.8,1),.06,700,True,0),(flame,flat_((255,150,50)),(-1,-.6,.2),(1.1,.8,2.5),.06,220,False,1)],area=1.5)
# площадь
def altar(p): return mins(cyl(p,(0,0,-.4),4.4,.85,4.3,8),cyl(p,(0,0,.4),3.7,.55,3.6,8),cyl(p,(0,0,.9),3.0,.75,2.8,8))
def altp(p): return mins(*[mins(box(p,(3.55*cos(t),3.55*sin(t),1.3),(.36,.36,1.2),(0,0,np.degrees(t)),.02),box(p,(3.55*cos(t),3.55*sin(t),2.6),(.48,.48,.14),(0,0,np.degrees(t)),.02)) for t in np.arange(4)*np.pi/2+np.pi/8])
def altg(p): a=np.hypot(p[...,0],p[...,1]); d=np.maximum(np.abs(a-2.2)-.15,np.abs(p[...,2]-1.62)-.09); return mins(d,*[crystal(p,(3.55*cos(t),3.55*sin(t),2.65),(3.55*cos(t),3.55*sin(t),3.75),.24,.5) for t in (np.arange(4)*np.pi/2+np.pi/8)])
MA=((156,150,146),(202,196,184),(98,94,108),(236,230,214),(64,60,74),(3,3,3))
prop('Altar',[(altar,paint(altar,*MA,moss=.15,k=1.4),(-4.7,-4.7,-.5),(4.7,4.7,1.9),.09,700,True,0),(altp,paint(altp,*MA,k=1.4),(-4.7,-4.7,0),(4.7,4.7,2.9),.07,500,True,0),(altg,flat_((255,255,255)),(-4,-4,1.4),(4,4,3.9),.07,700,True,1)],area=5.,most=24)
def ring(p,R_,w,t): a=np.hypot(p[...,0],p[...,2]-6.6); return np.maximum(np.abs(a-R_)-w,np.abs(p[...,1])-t)
def portal(p):
    x,z=p[...,0],p[...,2]-6.6; t=np.arctan2(z,x); w=2*np.pi/14; k=np.abs((t+w/2)%w-w/2)*np.hypot(x,z); d=ring(p,5.4,.95,.95); d=np.maximum(d,.09-np.maximum(np.abs(k-w/2*np.hypot(x,z)),ring(p,5.4,.72,.72)))
    d=mins(d,box(p,(0,0,.1),(5.4,2.0,.55),r=.08),box(p,(0,0,.75),(3.9,1.5,.4),r=.08)); q=sym(p); d=mins(d,box(q,(5.9,0,2.2),(.85,1.25,2.4),(0,0,0),.1),box(q,(5.9,0,4.8),(1.05,1.45,.3),(0,0,0),.08)); return np.minimum(d,crystal(p,(0,0,12.4),(0,0,15.2),.9,.55))
def pring(p): x,z=p[...,0],p[...,2]-6.6; a=np.hypot(x,z); t=(np.arctan2(z,x)/(2*np.pi/14))%1; q=np.maximum(np.maximum(np.abs(a-5.4)-.3,np.abs(t-.5)*2.2*a/5.4-.42),np.abs(np.abs(p[...,1])-.95)-.09); s=sym(p); return mins(q,crystal(s,(5.9,0,5.0),(5.9,0,7.0),.42,.5))
prop('Portal',[(portal,paint(portal,(128,126,140),(178,176,180),(78,76,98),(220,216,214),(50,48,66),(2.2,2.2,2.2),moss=.35,k=1.7),(-7.2,-2.2,-.5),(7.2,2.2,15.4),.14,2600,True,0),(pring,flat_((255,255,255)),(-6.6,-1.2,.6),(6.6,1.2,12.6),.08,900,True,1)],area=7.,most=40)
def lamp(p): return mins(cyl(p,(0,0,-.2),.62,.5,.5,8),cyl(p,(0,0,.2),.24,5.4,.17,8),cone(p,(0,0,5.3),(1.35,0,6.1),.12,.09),cone(p,(1.35,0,6.1),(1.35,0,5.5),.05,.05),cyl(p,(1.35,0,5.3),.42,.16,.12,6),cyl(p,(1.35,0,4.15),.36,.14,.36,6),*[cone(p,(1.35+.33*cos(a),.33*sin(a),4.2),(1.35+.33*cos(a),.33*sin(a),5.35),.05,.05) for a in np.arange(6)*np.pi/3])
lampg=lambda p: ell(p,(1.35,0,4.8),(.25,.25,.42)); prop('Lamp',[(lamp,paint(lamp,(70,66,80),(110,106,116),(44,42,56),(170,160,150),(30,28,38),(5,5,3)),(-.8,-.8,-.2),(2,.8,6.4),.055,900,True,0),(lampg,flat_((255,206,120)),(1,-.4,4.3),(1.7,.4,5.3),.05,90,False,1)],area=1.)
def pillar(p,h,broken): d=mins(box(p,(0,0,.1),(1.25,1.25,.4),r=.06),cyl(p,(0,0,.4),1.05,.4,.95)); t=np.arctan2(p[...,1],p[...,0]); c=cyl(p,(0,0,.7),.86+.05*np.cos(12*t),h,.74+.05*np.cos(12*t)); c=np.maximum(c,p[...,2]-h-.6*noise(p*1.7,4)) if broken else c; d=np.minimum(d,c); return d if broken else mins(d,cyl(p,(0,0,h+.6),.86,.45,1.15),box(p,(0,0,h+1.25),(1.3,1.3,.26),r=.06))
P1,P2=lambda p: pillar(p,8,False),lambda p: np.minimum(pillar(p,4.2,True),rock(p,(1.9,-.8,.4),(.8,.7,.6),50)); MARB=((190,184,176),(226,222,210),(126,122,136),(250,246,234),(86,82,96),(3,3,1.2))
prop('Column',[(P1,paint(P1,*MARB,moss=.15,k=1.2),(-1.5,-1.5,-.3),(1.5,1.5,9.7),.09,1300,False,0)],most=10); prop('Ruin',[(P2,paint(P2,*MARB,moss=.6,k=1.2),(-1.5,-1.7,-.3),(2.9,1.5,5.6),.09,900,False,0)],most=10)
def housew(p): q=sym(p); return mins(box(p,(0,0,2.9),(4.2,3.4,2.3),r=.05),np.maximum(np.abs(p[...,1])-.0-3.3*(1-(p[...,2]-5.2)/4.6),np.maximum(np.abs(p[...,0])-4.1,5.0-p[...,2]))*.8)
def houset(p):   # балки, углы, дверь, окна
    q=np.abs(p); q[...,2]=p[...,2]; d=mins(box(q,(4.2,3.4,2.9),(.24,.24,2.5),r=.04),box(q,(0,3.42,5.2),(4.6,.24,.22),r=.04),box(q,(4.25,0,5.2),(.2,3.6,.22),r=.04),box(q,(0,3.45,2.9),(4.2,.13,.16),r=.03),box(q,(4.25,0,2.9),(.13,3.4,.16),r=.03))
    d=mins(d,box(p,(0,-3.5,1.9),(1.0,.16,1.8),r=.05),box(q,(2.7,3.48,3.95),(.72,.14,.72),r=.03),cone(q,(4.25,3.2,5.4),(4.25,0,9.7),.18,.18)); return d
def roof(p):
    z=p[...,2]+.35*(np.abs(p[...,0])/5)**2*0; s=(np.abs(p[...,1])*4.7+(z-9.95)*4.1)/np.hypot(4.7,4.1); row=.09*np.abs(((s*0+z*1.35)%1)-.0); d=np.maximum(np.abs(s-.05-row*.9)-.22,np.maximum(np.abs(p[...,0])-5.0,4.55-z)); return mins(np.maximum(d,np.abs(p[...,1])-4.8),cone(p,(-5.1,0,10.05),(5.1,0,10.05),.24,.24),box(p,(2.6,1.5,9.3),(.65,.65,2.1),r=.06))
def base_(p): return box(p,(0,0,.3),(4.55,3.75,.75),r=.1)
hwin=lambda p: box(np.stack([np.abs(p[...,0]),np.abs(p[...,1]),p[...,2]],-1),(2.7,3.56,3.95),(.5,.12,.5),r=.02)
def croof(col): 
    def g(p): c=paint(roof,*col,(2,2,2),k=1.5)(p); r=np.floor(p[...,2]*1.35); q=np.floor(p[...,0]*1.1+(r%2)*.5); n=h3(np.stack([q,r,r*0],-1),3); e=(p[...,2]*1.35)%1; s=np.abs(((p[...,0]*1.1+(r%2)*.5)%1)-.5); c=c*(.8+.4*n)[...,None]*(1-.45*st(.2,.02,e)-.25*st(.43,.5,s))[...,None]; m=(np.abs(p[...,0]-2.6)<.75)&(np.abs(p[...,1]-1.5)<.75)&(p[...,2]>8.6); return np.where(m[...,None],C(140,132,130)*(.8+.4*noise(p*2.4,3))[...,None],c)
    return g
PL=((228,212,182),(244,232,204),(168,146,130),(250,242,222),(130,108,96),(1.6,1.6,1.6)); BEAM=((104,68,46),(140,98,64),(66,44,38),(176,130,86),(44,30,28),(5,5,2))
for nm,col in (('HouseBlue',((62,92,142),(92,130,184),(40,58,100),(140,176,214),(30,40,70))),('HouseRed',((156,70,56),(194,104,76),(100,44,46),(226,148,108),(66,30,34)))):
    prop(nm,[(housew,paint(housew,*PL,k=1.6),(-4.5,-3.7,.5),(4.5,3.7,10.1),.15,260,True,0),(houset,paint(houset,*BEAM,k=1.4),(-4.8,-3.9,-.2),(4.8,3.9,10.1),.09,1700,True,0),(roof,croof(col),(-5.4,-5,4.3),(5.4,5,11.6),.11,1500,True,0),(base_,paint(base_,*STONE,moss=.4,k=1.5),(-4.8,-4,-.6),(4.8,4,1.2),.13,120,True,0),(hwin,flat_((255,204,120)),(-3.4,-3.8,3.3),(3.4,3.8,4.6),.06,120,True,1)],area=12.,most=16)
def bpole(p): return mins(cyl(p,(0,0,-.2),.7,.5,.55,8),cyl(p,(0,0,.2),.15,10.2,.12,8),cone(p,(-1.7,0,9.6),(1.7,0,9.6),.12,.12),crystal(p,(0,0,10.3),(0,0,11.4),.24,.6),ell(sym(p),(1.75,0,9.6),(.22,.22,.22)))
def bcl(p): y=p[...,1]-.18*np.sin(p[...,2]*.9)*st(9.4,5,p[...,2])+.16; z=p[...,2]; e=3.6+1.1*np.abs(p[...,0])/1.45*0+.9*(1-np.abs(np.abs(p[...,0])/1.45-.5)*2)*-1; return np.maximum(np.abs(y)-.07,np.maximum(np.abs(p[...,0])-1.45,np.maximum(z-9.6,e-z)))*.8
def emb(p): x,z=p[...,0],p[...,2]; y=p[...,1]-.18*np.sin(z*.9)*st(9.4,5,z)+.16; d=np.minimum(np.abs(np.hypot(x,z-7)-.85)-.1,stroke(x,z,[(0,6.3,0,7.7),(-.5,7.2,0,7.7),(.5,7.2,0,7.7),(-.45,6.6,.45,6.6)])-.09); return np.maximum(d,np.abs(y)-.13)*.8
prop('Banner',[(bpole,paint(bpole,*WOOD),(-2.1,-.8,-.2),(2.1,.8,11.5),.07,700,True,0),(bcl,paint(bcl,(74,56,148),(104,82,190),(48,34,100),(150,124,226),(32,22,70),(3,1,.7)),(-1.6,-.5,2.4),(1.6,.5,9.8),.05,500,False,0),(emb,flat_((240,196,98)),(-1.1,-.6,5.9),(1.1,.4,8.1),.035,700,False,0)],area=3.)
def well(p):   # чаша фонтана с кристаллом посередине
    a=np.hypot(p[...,0],p[...,1]); d=np.maximum(cyl(p,(0,0,-.3),6.2,1.7,6.0,12),-cyl(p,(0,0,.5),5.3,3,5.3)); d=mins(d,cyl(p,(0,0,-.3),1.9,2.6,1.3,8),cyl(p,(0,0,2.2),2.0,.4,2.2,8)); return mins(d,*[box(p,(6.0*cos(t),6.0*sin(t),.9),(.55,.55,1.3),(0,0,np.degrees(t)),.08) for t in np.arange(6)*np.pi/3])
wcr=lambda p: mins(crystal(p,(0,0,6.0),(0,0,10.6),1.25,.62),np.maximum(crystal(p,(0,0,6.1),(0,0,3.6),1.25,.9),-9)); wsm=lambda p: mins(*[crystal(p,(2.6*cos(t),2.6*sin(t),5.2+.5*sin(3*t)),(2.6*cos(t),2.6*sin(t),6.9+.5*sin(3*t)),.3,.5) for t in np.arange(5)*1.257],wcr(p))
prop('Fountain',[(well,paint(well,*MARB,moss=.2,k=1.5),(-6.9,-6.9,-.5),(6.9,6.9,2.8),.13,1900,True,0),(wsm,flat_((150,120,255)),(-3.2,-3.2,3.4),(3.2,3.2,10.8),.09,360,True,1)],area=8.,most=30)
def cart(p): q=p.copy(); q[...,0]=np.abs(p[...,0]); w=np.stack([q[...,0]-1.45,p[...,1]-.3,p[...,2]-1.0],-1); a=np.hypot(w[...,1],w[...,2]); t=np.arctan2(w[...,2],w[...,1]); wh=np.maximum(mins(np.abs(a-.9)-.12,a-.2,np.maximum(np.abs(np.sin(t*4))*a-.1,a-.9)),np.abs(w[...,0])-.1); b=np.maximum(box(p,(0,0,1.75),(1.2,2.1,.55),r=.04),-box(p,(0,0,2.1),(1.05,1.95,.6),r=.03)); return mins(wh,b,cone(q,(.9,-2,1.4),(.75,-4.1,1.0),.09,.08),cone(p,(-1.4,.3,1),(1.4,.3,1),.1,.1))
def goods(p): return mins(rock(p,(-.45,-.8,2.0),(.55,.6,.6),60,6),box(p,(.45,.6,2.1),(.5,.6,.5),(0,0,12),.06),cyl(p,(-.45,1.0,1.5),.42,1.2,.38),box(p,(.4,-1.0,1.9),(.45,.5,.35),(0,0,-15),.05))
prop('Cart',[(cart,paint(cart,*WOOD),(-1.8,-4.3,-.05),(1.8,2.4,2.5),.06,1500,True,0),(goods,paint(goods,(176,128,84),(214,170,112),(110,76,60),(240,204,150),(70,48,42),(4,4,4)),(-1.1,-1.7,1.4),(1.1,1.6,2.8),.06,420,True,0)],area=1.5)

# наставник: старый призыватель в капюшоне с посохом
def robe(p):
    q=sym(p); d=su(cone(p,(0,.05,0),(0,0,3.4),1.25,.62),ell(p,(0,0,3.45),(.85,.6,.5)),.3); d=d-.05*np.sin(np.arctan2(p[...,1],p[...,0])*9)*st(2.6,.2,p[...,2]); d=np.maximum(d,-p[...,2])
    d=su(d,chain(q,[(.7,0,3.45,.34),(1.05,-.1,2.7,.36),(1.0,-.75,2.45,.44)],.1),.12); h=su(ell(p,(0,.08,4.45),(.62,.66,.72)),cone(p,(0,.3,4.8),(0,1.0,4.9),.42,.06),.25); return np.maximum(su(d,h,.2),-ell(p,(0,-.55,4.4),(.42,.5,.52)))
def trim(p): q=sym(p); a=np.hypot(p[...,0],p[...,1]-.02); return mins(np.maximum(np.abs(a-.99)-.07,np.abs(p[...,2]-1.55)-.09),np.maximum(cone(p,(0,-.0,2.6),(0,0,2.85),.86,.83),np.abs(p[...,2]-2.7)-.12),np.maximum(cone(q,(1.0,-.7,2.46),(.99,-1.0,2.38),.47,.47),np.abs(p[...,1]+.98)-.09),ell(p,(0,-.62,3.6),(.17,.12,.2)))
def face(p): q=sym(p); d=su(ell(p,(0,-.2,4.4),(.38,.4,.46)),ell(p,(0,-.62,4.34),(.09,.13,.15)),.05); d=su(d,ell(q,(.95,-1.25,2.42),(.16,.24,.15)),.02); return d
def beard(p): q=sym(p); d=su(cone(p,(0,-.5,4.15),(0,-.72,2.95),.31,.04),ell(q,(.16,-.58,4.2),(.2,.1,.08)),.08); return mins(d-.02*np.sin(p[...,0]*40),ell(q,(.17,-.58,4.6),(.14,.07,.05)))
def staff(p): return mins(chain(p,[(1.0,-1.3,0,.09),(1.02,-1.28,2.6,.1),(.98,-1.3,5.4,.1)],.05),chain(p,[(.98,-1.3,5.4,.1),(1.4,-1.3,5.75,.08),(1.35,-1.3,6.4,.05),(1.05,-1.3,6.7,.03)],.05),chain(p,[(.98,-1.3,5.4,.1),(.62,-1.3,5.8,.07),(.66,-1.3,6.3,.03)],.05))
def mgl(p): q=sym(p); return mins(crystal(p,(1.0,-1.3,5.72),(1.0,-1.3,6.5),.19,.45),ell(q,(.15,-.56,4.45),(.07,.06,.04)))
prop('Mentor',[(robe,paint(robe,(70,58,140),(98,86,184),(42,32,86),(150,136,226),(28,20,58),(4,4,1)),(-1.7,-1.6,-.05),(1.7,1.5,5.5),.06,1700,False,0),(trim,flat_((226,178,84)),(-1.7,-1.3,1.3),(1.7,1.2,3.95),.04,700,False,0),(face,paint(face,(224,172,138),(244,200,166),(170,116,98),(255,226,200),(120,76,66),(6,6,6)),(-1.3,-1.6,2.1),(1.3,.4,5.0),.04,420,False,0),
 (beard,paint(beard,(226,224,230),(250,250,252),(168,168,190),(255,255,255),(130,128,150),(9,2,2)),(-.6,-1,2.8),(.6,-.2,4.8),.035,420,False,0),(staff,paint(staff,*WOOD),(.4,-1.5,-.05),(1.6,-1.1,6.8),.045,320,False,0),(mgl,flat_((120,220,255)),(-.4,-1.6,4.3),(1.4,-.4,6.6),.03,160,True,1)],area=1.,most=10)
