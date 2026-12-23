# Гарпия: дева-птица, вместо рук крылья грозовых цветов, грудь в перьях, хищные лапы, хохол назад
from sdf import *
from props import flat_
from phoenix import ARM,WN,feathers
HC=A(0,-.28,5.42); LG=[(.3,.02,2.75),(.42,-.46,1.98),(.4,.16,1.12)]
def torso(p):
    d=ell(p,(0,.08,2.85),(.46,.4,.42)); d=su(d,cone(p,(0,.05,3.0),(0,.0,3.6),.33,.33),.15); d=su(d,ell(p,(0,-.02,4.05),(.55,.42,.56)),.18); return su(d,cone(p,(0,.0,4.4),(0,-.18,5.05),.24,.17),.14)
def head(p):
    q=p-HC; d=ell(q,(0,.02,.05),(.37,.4,.42)); d=su(d,ell(q,(0,-.13,-.17),(.26,.27,.24)),.12); d=su(d,ell(q,(0,-.34,-.34),(.075,.07,.07)),.06); d=su(d,chain(q,[(0,-.34,.14,.05),(0,-.5,-.02,.055),(0,-.55,-.12,.02)],.04),.05)
    d=su(d,cone(q,(.05,-.36,.17),(.3,-.24,.27),.045,.05),.04); d=ss(d,ell(q,(.165,-.38,.05),(.115,.08,.07),(0,-24,10)),.03); return su(d,ell(q,(0,-.36,-.235),(.075,.04,.022)),.02)
def body(p0):
    p=sym(p0); d=su(torso(p),head(p),.05); d=su(d,ell(p,(.5,.08,4.38),(.28,.27,.27)),.14); d=su(d,chain(p,[(*ARM[0],.25),(*ARM[1],.17),(*ARM[2],.1)],.1),.12)
    return su(d,chain(p,[(*LG[0],.36),(.37,-.24,2.35,.33),(*LG[1],.19)],.12),.16)
def talons(p0):
    p=sym(p0); d=chain(p,[(*LG[1],.13),(*LG[2],.11)],.05); o=A(*LG[2])
    for a in (-34,0,34,180): u=A(sin(radians(a)),-cos(radians(a)),0); k=.46 if a!=180 else .32; d=su(d,chain(p,[(*o,.12),(*(o+u*k-A(0,0,.06)),.1),(*(o+u*(k+.2)-A(0,0,.22)),.08),(*(o+u*(k+.16)-A(0,0,.5)),.012)],.04),.04)
    return d
FE=feathers()
def wing(p):
    d=np.full(p.shape[:-1],9.)
    for it in FE: d=add(d,p,lambda q:blade(q,*it),np.minimum(it[0],it[1])-it[2],np.maximum(it[0],it[1])+it[2],.02)
    return d
def wingr(p): return wing(p*A(-1,1,1))
DN=[]; g_=np.random.RandomState(3)   # перья на груди, бёдрах и шее рядами
for z,rx_,ry_,L,n in ((4.62,.4,.34,.62,13),(4.3,.52,.4,.62,15),(3.98,.52,.4,.6,14),(3.68,.4,.34,.5,12),(3.2,.4,.36,.66,13),(2.95,.46,.42,.7,13)):
    for i in range(n): a=2*np.pi*(i+.5*(n%2))/n; o=A(sin(a),-cos(a),0); DN.append((A(o[0]*rx_*.85,o[1]*ry_*.85,z),A(o[0]*(rx_+.16),o[1]*(ry_+.16),z-L*g_.uniform(.85,1.1)),.2,.09,o+A(0,0,.3),.03,.05))
for x in (-1,1):
    for a in np.arange(8)*np.pi/4: o=A(sin(a),-cos(a),0); DN.append((A(.36*x,-.2,2.5)+o*.26,A(.41*x,-.42,1.85)+o*.33,.19,.08,o+A(0,0,.2),.03,.04))
def down(p): return blades(p,DN,.03)
TL=[(A(x*.4,.36,2.85),A(x*1.5,1.5-.25*abs(x),1.15+.35*abs(x)),.27,.08,A(0,.75,.75),.05,-.12) for x in (-.9,-.6,-.3,0,.3,.6,.9)]
def tail(p): return blades(p,TL,.02)
HR=[]
for i in range(15): a=np.radians(-112+16*i); o=A(sin(a),cos(a),0); L=1.15 if abs(a)<1.2 else .75; HR.append((HC+A(o[0]*.22,o[1]*.24,.28),HC+A(o[0]*.62,.1+o[1]*(.95 if abs(a)<1.2 else .6),.28-L*g_.uniform(.8,1.1)),.24,.1,o+A(0,0,.5),.02,.2))
for i,x in enumerate((-.26,-.13,0,.13,.26)): HR.append((HC+A(x*.8,-.12,.36),HC+A(x*2.4,.72,1.25-abs(x)*1.6),.17,.07,A(.0,-.7,.7),.015,.16))
def hair(p): return np.maximum(blades(p,HR,.04),-ell(p,HC+A(0,-.3,-.06),(.27,.28,.3)))
def gold(p0):   # венец, ожерелье, кольца на лапах
    p=sym(p0); q=p-HC; r=np.hypot(q[...,0]/.41,(q[...,1]-.02)/.44); d=np.maximum(np.abs(r-1)*.41-.03,np.abs(q[...,2]-.3-.12*q[...,1]*-1)-.045); d=np.minimum(d,blade(q,(0,-.42,.32),(0,-.5,.66),.13,.05,(0,-1,.1),.015))
    d=np.minimum(d,np.hypot(np.hypot(p[...,0]/1.0,(p[...,1]+.09)/.95)-.27,p[...,2]-4.78)-.055); u=A(*LG[2])-A(*LG[1]); u/=np.linalg.norm(u); v=p-A(*LG[1]); h=v@u; e=np.linalg.norm(v-h[...,None]*u,axis=-1); return np.minimum(d,np.hypot(e-.14,np.abs(h-.45)-.07)-.045)
def gems(p0): p=sym(p0); return np.minimum(crystal(p,(0,-.4,4.8),(0,-.5,4.42),.1,.6),ell(p,HC+A(0,-.45,.42),(.05,.05,.08)))
def eyes(p0): return ell(sym(p0)-HC,(.165,-.325,.045),(.085,.055,.05),(0,-24,10))
def storm(t): return mix(mix(mix(np.broadcast_to(C(66,60,112),t.shape+(3,)).copy(),C(84,104,178),st(0,.4,t)),C(120,196,214),st(.38,.74,t)),C(236,250,252),st(.78,1.,t))
def cbody(p0):
    c,N,ao,cv=paintbase(body,p0,C(206,196,216),C(236,226,236),C(140,124,176),C(250,244,250),C(84,70,120),(9,9,9),.1,1.2); p=sym(p0); q=p-HC; c=mix(c,C(78,78,140),np.maximum(st(4.72,4.6,p[...,2]),st(.45,.6,p[...,0])*(p[...,2]<5.6)*(p[...,1]>-.35))*.85)
    c=mix(c,C(150,70,120),inside(ell(np.stack([q[...,0],q[...,1],q[...,2]-1.0*q[...,0]**2],-1),(0,-.375,-.24),(.08,.07,.025)),.01)*.85); c=mix(c,C(52,44,96),inside(ell(q,(.18,-.34,.06),(.15,.12,.085),(0,-24,10)),.02)*.75); return mix(c,C(60,54,110),inside(ell(q,(.17,-.36,.2),(.13,.09,.018),(0,-24,8)),.01)*.8)
def cwing(p0): p=sym(p0); return storm(st(.0,1.02,along(p,FE)))*(.72+.5*noise(p*A(5,5,5),4))[...,None]
def cdown(p): return storm(.05+.95*along(p,DN))*(.75+.45*noise(p*A(9,9,4),5))[...,None]
def ctail(p): return storm(along(p,TL))*(.75+.45*noise(p*A(9,9,4),5))[...,None]
def chair(p): t=along(p,HR); return mix(mix(np.broadcast_to(C(52,44,96),p.shape).copy(),C(100,84,176),st(.1,.6,t)),C(150,226,232),st(.6,1,t))*(.75+.45*noise(p*A(11,11,3),6))[...,None]
def ctal(p0): return paintbase(talons,p0,C(214,170,92),C(246,214,140),C(140,96,66),C(255,240,196),C(70,44,44),(9,9,9),.3)[0]*(1-.7*st(.98,.78,p0[...,2]))[...,None]
def cgold(p0): return paintbase(gold,p0,C(214,164,72),C(255,224,132),C(140,92,54),C(255,246,196),C(90,54,40),(8,8,8),.2)[0]
PARTS=[('Body',body,(-2.6,-1.0,1.7),(2.6,.8,6.0),.03,5200,False,1024,cbody,.65,0),('Talons',talons,(-1.0,-.95,.4),(1.0,.8,2.2),.022,1500,False,128,ctal,.45,0),('WingL',wing,(.2,-.7,1.9),(5.4,1.6,6.7),.034,2700,False,512,cwing,.7,.08),('WingR',wingr,(-5.4,-.7,1.9),(-.2,1.6,6.7),.034,2700,False,512,cwing,.7,.08),
 ('Down',down,(-1.0,-1.0,1.6),(1.0,.9,4.9),.028,2600,False,256,cdown,.8,0),('Tail',tail,(-1.6,.2,.8),(1.6,1.8,3.1),.03,700,False,128,ctail,.7,.05),('Hair',hair,(-1.0,-.7,4.0),(1.0,1.2,7.0),.026,1700,False,256,chair,.7,.05),('Gold',gold,(-.7,-.9,1.3),(.7,.5,6.3),.018,1100,False,128,cgold,.3,0),
 ('Gems',gems,(-.2,-.9,4.3),(.2,-.3,6.1),.014,160,False,64,flat_((130,240,255)),.3,1.),('Eyes',eyes,(-.3,-.75,5.35),(.3,-.5,5.55),.008,160,False,64,flat_((170,255,250)),.3,1.)]
