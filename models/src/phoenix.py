# Феникс: огненная птица, парит стоймя, крылья в три ряда перьев, хвост из пяти длинных лент
from sdf import *
from props import flat_
HC=A(0,-1.0,5.45); ARM=[A(.5,.1,4.35),A(1.35,.35,4.95),A(2.35,.05,5.35)]
LG=[(.3,-.05,2.75),(.36,-.32,2.25),(.34,.02,1.75)]
def body(p0):
    p=sym(p0); d=ell(p,(0,-.05,3.7),(.66,.66,.98),(14,0,0)); d=su(d,ell(p,(0,.18,2.9),(.42,.44,.6)),.25); d=su(d,chain(p,[(0,-.15,4.35,.5),(0,-.45,4.75,.34),(0,-.62,5.1,.3),(0,-.85,5.38,.34)],.15),.2)
    d=su(d,ell(p,HC,(.36,.44,.36)),.12); d=su(d,cone(p,HC+A(.08,-.32,.16),HC+A(.34,-.08,.24),.07,.09),.05); d=su(d,chain(p,[(*LG[0],.3),(*LG[1],.17)],.1),.12)
    return su(d,chain(p,[(*ARM[0],.26),(*ARM[1],.17),(*ARM[2],.1)],.1),.12)
def beak(p0):
    p=sym(p0); q=p-HC; d=chain(q,[(0,-.32,.02,.2),(0,-.62,.0,.14),(0,-.86,-.12,.07),(0,-.92,-.28,.01)],.05); d=su(d,cone(q,(0,-.3,-.12),(0,-.68,-.16),.13,.05),.03)
    d=np.minimum(d,chain(p,[(*LG[1],.1),(*LG[2],.085)],.05))
    for a in (-32,0,32,180): u=A(sin(radians(a)),-cos(radians(a)),0); o=A(*LG[2]); k=.34 if a!=180 else .24; d=su(d,chain(p,[(*o,.09),(*(o+u*k-A(0,0,.08)),.075),(*(o+u*(k+.12)-A(0,0,.24)),.06),(*(o+u*(k+.06)-A(0,0,.42)),.008)],.03),.03)
    return d
E1,E2=A(.92,.12,.38),A(.1,.28,-.96); WN=np.cross(E1,E2); WN/=np.linalg.norm(WN)
def feathers():
    out=[]
    for lay,(n,L1,L2,w,off) in enumerate([(13,2.9,1.9,.27,0),(11,1.7,1.2,.24,.09),(8,.9,.7,.22,.16)]):
        for i in range(n):
            t=i/(n-1); al=radians(2+90*t**.75); u=E1*cos(al)+E2*sin(al); s=(1-t)*2; j=min(int(s),1); o=ARM[j]+(ARM[j+1]-ARM[j])*(s-j) if t<1 else ARM[0]; L=L1+(L2-L1)*t+.16*(i%2); out.append((o+WN*off,o+WN*off+u*L,w,.07,WN,.03,-.2))
    return out
FE=feathers()
def wing(p):
    d=np.full(p.shape[:-1],9.)
    for it in FE: d=add(d,p,lambda q:blade(q,*it),np.minimum(it[0],it[1])-it[2],np.maximum(it[0],it[1])+it[2],.02)
    return d
def wingr(p): return wing(p*A(-1,1,1))
RB=[[A(0,.3,2.5),A(.0+.05*k,.75+.1*abs(k),1.9),A(.42*k,1.05,1.15),A(.75*k,1.0+.15*abs(k),.3-.25*(2-abs(k))),A(1.0*k,1.45,-.45-.45*(2-abs(k)))] for k in (-2,-1,0,1,2)]
RS=[spline(r,15) for r in RB]; TIP=[(r[-1],r[-1]-r[-2]) for r in RS]
def tail(p):
    d=np.full(p.shape[:-1],9.)
    for r in RS:
        u=np.linspace(0,1,15); w=.17-.09*u+.06*np.sin(u*np.pi); d=np.minimum(d,chain(p,[(*c,k) for c,k in zip(r,w)],.03))
        e=r[-1]; v=r[-1]-r[-3]; v/=np.linalg.norm(v); d=su(d,blade(p,e-v*.25,e+v*.75,.36,.13,A(0,1,.2),.02),.08)
    return d
SM=[(A(x,.2+.05*abs(x),2.75),A(x*2.4,.75,1.55-.2*(1-abs(x))),.24,.09,A(0,-1,-.3),.03,-.1) for x in (-.36,-.18,0,.18,.36)]
CR=[(HC+A(x,.02,.28),HC+A(x*2.6,.62+.2*(1-abs(x)*3),1.15-abs(x)*1.4),.13,.07,A(0,-.8,.6),.012,.14) for x in (-.2,-.1,0,.1,.2)]
RF=[(A(.0,-.35,4.75)+A(sin(a)*.34,-cos(a)*.3,-.1*k),A(.0,-.35,4.75)+A(sin(a)*(.72+.1*k),-cos(a)*(.62+.12*k),-.6-.3*k),.21,.09,A(sin(a),-cos(a),.3),.02,.05) for k in (0,1) for a in np.linspace(-1.9,1.9,8+k)]
def plume(p): return np.minimum(blades(p,SM+RF,.04),blades(p,CR,.05))
def eyes(p0): return ell(sym(p0)-HC,(.3,-.24,.08),(.07,.1,.065),(0,-14,20))
def gemf(p): d=np.full(p.shape[:-1],9.); return np.minimum.reduce([ell(p,tuple(e+v/np.linalg.norm(v)*.3-A(0,.09,0)),(.1,.09,.14)) for e,v in TIP])
def fire(t): return mix(mix(mix(np.broadcast_to(C(255,240,168),t.shape+(3,)).copy(),C(255,190,60),st(0,.3,t)),C(244,104,34),st(.28,.68,t)),C(176,34,46),st(.7,1.,t))
def cbody(p0):
    c,N,ao,cv=paintbase(body,p0,C(236,132,44),C(255,196,96),C(196,66,38),C(255,236,168),C(120,24,32),(10,10,3),.36,1.3); p=sym(p0); c=mix(c,C(255,222,130),inside(ell(p,(0,-.62,3.7),(.42,.4,.9)),.15)*.7); s=np.abs(((p[...,2]*5+np.abs(((p[...,0]*4)%1)-.5)*1.2)%1)-.5); c=mix(c,C(186,56,34),st(.1,.0,s)*(p[...,2]<4.4)*(p[...,2]>2.6)*.55)
    c=mix(c,C(196,44,44),st(5.0,5.7,p[...,2])*(p[...,1]>-1.15)*.75); return mix(c,C(60,16,28),inside(ell(p-HC,(.3,-.28,.09),(.12,.2,.1),(0,-14,20)),.03)*.9)
def cwing(p0):
    p=p0*A(np.sign(p0[...,0].mean()) or 1,1,1) if 0 else sym(p0); t=along(p,FE); c=fire(st(.02,1.,t)); r=.7+.5*noise(p*A(6,6,6),4); return mix(c,C(255,150,48),st(.45,.75,noise(p*2.2,8))*.35)*(.85+.25*noise(p*9,3))[...,None]
def ctail(p): t=st(2.5,-1.6,p[...,2]); return fire(.15+.8*t)*(.82+.35*noise(p*A(10,10,3),3))[...,None]
def cpl(p): t=along(p,SM+RF+CR); return fire(.12+.85*t)*(.8+.35*noise(p*A(12,12,4),5))[...,None]
def cbeak(p0): return paintbase(beak,p0,C(226,168,60),C(255,218,120),C(160,96,48),C(255,240,180),C(84,36,34),(8,8,8),.3)[0]
PARTS=[('Body',body,(-2.6,-1.6,2.1),(2.6,.9,6.0),.03,5200,False,512,cbody,.7,.3),('Beak',beak,(-.8,-2.0,1.2),(.8,.5,5.7),.022,1300,False,128,cbeak,.4,0),('WingL',wing,(.2,-.7,1.9),(5.4,1.6,6.7),.034,2700,False,512,cwing,.7,.45),('WingR',wingr,(-5.4,-.7,1.9),(-.2,1.6,6.7),.034,2700,False,512,cwing,.7,.45),
 ('Tail',tail,(-2.6,.0,-2.4),(2.6,2.4,2.8),.034,2300,False,256,ctail,.6,.55),('Plume',plume,(-1.3,-1.6,1.1),(1.3,1.2,6.9),.028,2100,False,256,cpl,.6,.5),('Gems',gemf,(-2.6,.6,-2.2),(2.6,2.4,.3),.02,400,False,64,flat_((255,246,180)),.3,1.),('Eyes',eyes,(-.45,-1.4,5.35),(.45,-1.1,5.65),.01,160,False,64,flat_((255,255,220)),.3,1.)]
