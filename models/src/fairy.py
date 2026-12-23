# Фея-стражница: крылья ночного мотылька, доспех из лепестков, копьё с кристаллом света. Копьё в правой руке (x<0)
from sdf import *
SH,EL,WR,HA=(.5,.02,3.86),(.78,.16,3.18),(.9,-.18,2.62),(.92,-.32,2.44)
LEG=[(.2,.05,2.35,.23),(.26,-.1,1.55,.15),(.26,.06,1.15,.13),(.27,.14,.5,.08)]
def torso(p):
    d=ell(p,(0,.05,2.42),(.35,.29,.27)); d=su(d,cone(p,(0,.03,2.6),(0,.0,3.15),.24,.24),.12); d=su(d,ell(p,(0,-.02,3.46),(.39,.29,.4)),.14); return su(d,ell(p,(.42,.02,3.82),(.18,.18,.16)),.1)
def head(p):
    d=ell(p,(0,-.08,4.72),(.38,.4,.42)); d=su(d,ell(p,(0,-.22,4.52),(.26,.27,.24)),.12); d=su(d,ell(p,(0,-.42,4.36),(.07,.06,.06)),.06); d=su(d,cone(p,(0,-.46,4.68),(0,-.53,4.57),.025,.035),.05)
    d=ss(d,ell(p,(.165,-.47,4.7),(.105,.08,.075),(0,-12,10)),.03); d=su(d,ell(p,(0,-.44,4.44),(.06,.035,.022)),.02); d=su(d,cone(p,(0,.02,4.05),(0,-.04,4.4),.12,.12),.06)
    return su(d,blade(p,(.33,-.04,4.7),(.98,.2,5.02),.17,.06,(.2,-1,.15),.012,.06),.05)
def hands(p):
    d=ell(p,HA,(.095,.11,.12))
    for z in (-.08,0,.08): d=su(d,chain(p,[(.98,-.32,2.44+z,.042),(.98,-.46,2.44+z,.042),(.88,-.45,2.44+z,.036)],.02),.03)
    return d
def body(p0):
    p=sym(p0); d=su(torso(p),head(p),.05); d=su(d,chain(p,[(*SH,.145),(*EL,.105),(*WR,.075),(*HA,.07)],.07),.09); d=su(d,hands(p),.04); d=su(d,chain(p,LEG,.1),.1)
    return su(d,chain(p,[(.27,.14,.5,.08),(.28,.04,.32,.08),(.29,-.16,.1,.045)],.06),.06)
PL=[]   # доспех из лепестков: грудь, плечи, юбка, голени, наручи
def ring(n,z,r,L,w,fl,ph=0,t=.07):
    for i in range(n): a=2*np.pi*(i+ph)/n; o=A(sin(a),-cos(a),0); PL.append((A(o[0]*r[0],o[1]*r[1]+.03,z),A(o[0]*(r[0]+fl),o[1]*(r[1]+fl)+.03,z-L),w,t,o,.02,.07))
ring(9,2.58,(.33,.3),.95,.36,.42); ring(8,2.62,(.35,.32),.6,.32,.38,.5)
for x in (1,-1):
    for i in range(3): PL.append((A(x*(.34+.03*i),.0,4.06-.1*i),A(x*(.86+.09*i),-.02,3.92-.24*i),.38,.08,A(x*.5,0,1),.02,.08))
    PL.append((A(x*.27,-.06,1.0),A(x*.27,-.28,1.9),.2,.07,A(0,-1,.2),.02,.05)); PL.append((A(x*.88,-.22,2.6),A(x*.98,.12,3.3),.24,.06,A(x,-.2,0),.02,.04))
def petals(p): return blades(p,PL,.03)
def suit(p0):
    p=sym(p0); x,y,z=p[...,0],p[...,1],p[...,2]; t=torso(p); d=np.maximum(t-.045,np.maximum(z-3.98,2.3-z)); d=np.minimum(d,np.maximum(np.hypot(x,y-.03)-.37,np.abs(z-2.6)-.065)); d=np.minimum(d,np.maximum(chain(p,LEG,.1)-.035,2.35-z*0-9)) if 0 else d
    return np.minimum(d,np.minimum(np.maximum(chain(p,LEG,.1)-.04,np.maximum(z-1.35,.2-z)),np.maximum(chain(p,[(.27,.14,.5,.08),(.28,.04,.32,.08),(.29,-.2,.08,.04)],.06)-.035,-9)))
HR=[]; g=np.random.RandomState(5)
for i in range(13):
    a=np.radians(-114+19*i); o=A(sin(a),cos(a),0); L=1.5 if abs(a)<1.3 else .95; HR.append((A(o[0]*.2,-.04+o[1]*.22,5.02),A(o[0]*.62,.02+o[1]*.78,5.02-L-.15*g.rand()),.3,.13,o+A(0,0,.5),.02,.24))
for a in (-.7,-.25,.25,.7): HR.append((A(a*.2,-.2,5.08),A(a*.55,-.52,4.88-.1*abs(a)),.2,.08,A(a,-1,.6),.02,.1))
def hair(p): return np.maximum(blades(p,HR,.06),-ell(p,(0,-.42,4.62),(.3,.3,.27)))
def crown(p0):
    p=sym(p0); d=np.full(p.shape[:-1],9.)
    for x,y,L in ((0,-.4,.5),(.2,-.34,.36),(.34,-.18,.26)): d=np.minimum(d,blade(p,(x,y,5.02),(x*1.35,y*1.2,5.1+L),.15,.05,(x,y,.1),.015))
    r=np.hypot(p[...,0]/.41,(p[...,1]+.04)/.41); return np.minimum(np.minimum(d,np.maximum(np.abs(r-1)*.41-.03,np.abs(p[...,2]-5.0)-.045)),chain(p,[(.1,-.36,5.05,.022),(.22,-.62,5.5,.018),(.36,-.86,5.62,.05)],.02))
def poly2(x,y,P):
    from goblin import poly
    return poly(x,y,P)
U1=[(0,.0),(.5,.62),(1.25,1.45),(2.0,1.95),(2.45,1.9),(2.55,1.45),(2.3,1.05),(2.35,.75),(2.05,.35),(1.6,-.05),(.8,-.28)]; U2=[(0,0),(.7,-.12),(1.5,-.35),(1.85,-.75),(1.65,-1.15),(1.75,-1.7),(1.4,-2.35),(1.2,-1.8),(.95,-1.45),(.6,-1.35),(.25,-.8)]
WO,Wa=A(.1,.34,3.55),np.radians(28)
def wuv(p): q=p-WO; return q[...,0]*cos(Wa)+q[...,1]*sin(Wa),q[...,2],-q[...,0]*sin(Wa)+q[...,1]*cos(Wa)
def wings(p0):
    x,z,n=wuv(sym(p0)); a=poly2(x,z,U1); b=poly2(x,z,U2); s=np.minimum(a,b); n=n-.12*np.sin(np.clip(x,0,3)*.9)
    v=np.minimum(cone(np.stack([x,z,n],-1),(0,0,0),(2.3,1.8,0),.07,.03),cone(np.stack([x,z,n],-1),(0,0,0),(1.6,-1.3,0),.06,.025)); return np.minimum(np.maximum(s,np.abs(n+.02*(b<a))-.028)*.9,v)
def spots(p0):   # светящиеся глазки на крыльях
    x,z,n=wuv(sym(p0)); n=n-.12*np.sin(np.clip(x,0,3)*.9); r=np.hypot(x-1.85,z-1.3); q=np.hypot(x-1.3,z+.95); e=np.minimum(np.minimum(np.abs(r-.24)-.045,r-.1),np.minimum(np.abs(q-.18)-.04,q-.07)); return np.maximum(e,np.abs(n)-.045)
SP=A(-.95,-.46,2.44)
def spear(p):
    q=p-SP; z=q[...,2]; r=np.hypot(q[...,0],q[...,1]); d=cone(q,(0,0,-1.75),(0,0,2.1),.035,.045); d=np.minimum(d,cone(q,(0,0,-1.75),(0,0,-2.05),.07,.01)); t=np.arctan2(q[...,1],q[...,0])
    s=np.stack([np.abs(q[...,0]),q[...,1],z],-1); d=np.minimum(d,blade(s,(.0,0,2.05),(.34,0,2.75),.16,.06,(0,1,0),.015,-.12)); d=np.minimum(d,blade(np.stack([q[...,1],np.abs(q[...,0])*0+q[...,0],z],-1)*A(1,1,1),(0,0,2.0),(0,0,2.0),.1,.1,(0,1,0),.05)) if 0 else d
    return np.minimum(d,np.maximum(r-.075,np.abs(np.abs(z-2.02))-.07))
def crystal(p0):
    q=p0-SP; r=np.abs(q[...,0])*.9+np.abs(q[...,1])*.9; z=q[...,2]-2.2; k=np.minimum(z/.35,(1.15-z)/.8); d=np.maximum(r-.17*np.clip(k,-1,1),np.maximum(-z,z-1.15))*.7
    p=sym(p0); return np.minimum(d,np.minimum(ell(p,(0,-.33,3.86),(.075,.06,.1)),np.minimum(ell(p,(0,-.38,2.6),(.07,.05,.08)),ell(p,(.36,-.86,5.64),(.07,.07,.07)))))
def eyes(p0): return ell(sym(p0),(.165,-.41,4.7),(.085,.055,.065),(0,-12,10))
def cbody(p0):
    c,N,ao,cv=paintbase(body,p0,C(236,204,190),C(252,228,214),C(190,146,170),C(255,240,230),C(150,100,130),(9,9,9),.08,1.2); p=sym(p0); x,y,z=p[...,0],p[...,1],p[...,2]
    c=mix(c,C(108,92,150),st(2.6,2.45,z)*(x<.62)); c=mix(c,C(214,106,120),inside(ell(np.stack([x,y,z-1.4*x*x],-1),(0,-.46,4.435),(.062,.06,.022)),.01)*.85); c=mix(c,C(150,110,60),inside(ell(p,(.18,-.45,4.83),(.1,.08,.014),(0,-14,8)),.01)*.85); return mix(c,C(240,150,150),np.exp(-(np.linalg.norm(p-A(.25,-.4,4.56),axis=-1)/.09)**2)*.45)
def cpet(p): t=along(p,PL); c=mix(np.broadcast_to(C(250,226,150),p.shape).copy(),C(238,150,96),st(.0,.45,t)); c=mix(c,C(214,84,120),st(.4,.95,t)); return c*(.82+.3*noise(p*A(12,12,3),5))[...,None]
def cwing(p0):
    x,z,n=wuv(sym(p0)); r=np.hypot(x,z); s=np.minimum(poly2(x,z,U1),poly2(x,z,U2)); c=mix(np.broadcast_to(C(255,214,120),p0.shape).copy(),C(240,140,86),st(.3,1.3,r)); c=mix(c,C(168,74,128),st(1.0,2.2,r)); c=mix(c,C(255,236,190),st(-.17,-.11,s)*st(-.03,-.08,s)*.7); c=mix(c,C(84,44,96),st(-.1,-.02,s)*.9)
    t=np.arctan2(z,x); c=mix(c,C(110,50,90),st(.06,.015,np.abs(((t*5.5)%1)-.5)*r*.4)*st(.4,.8,r)*.45); return c*(.85+.25*noise(p0*5,3))[...,None]
def csuit(p0): c,N,ao,cv=paintbase(suit,p0,C(196,150,84),C(246,212,130),C(124,82,70),C(255,240,180),C(96,58,60),(9,9,9),.2,1.4); return c
def chair(p): t=along(p,HR); c=mix(np.broadcast_to(C(250,238,214),p.shape).copy(),C(240,190,130),st(.1,.7,t)); c=mix(c,C(226,120,120),st(.65,1,t)); return c*(.75+.4*noise(p*A(11,11,2),5))[...,None]
def cspear(p): z=(p-SP)[...,2]; return mix(np.broadcast_to(C(236,206,130),p.shape).copy(),C(150,96,70),((z>-1.6)&(z<1.9))*.95)
fl=lambda *c: lambda p: np.broadcast_to(C(*c),p.shape).copy()
PARTS=[('Body',body,(-1.15,-.7,-.02),(1.15,.5,5.25),.028,5400,False,1024,cbody,.6,0),('Petals',petals,(-1.2,-.9,.9),(1.2,.95,4.3),.026,2200,False,256,cpet,.6,0),('Suit',suit,(-.7,-.6,.0),(.7,.6,4.1),.028,1500,False,256,csuit,.35,0),('Hair',hair,(-.9,-.8,3.2),(.9,1.1,5.4),.028,1700,False,256,chair,.6,0),('Crown',crown,(-.6,-1.0,4.9),(.6,.5,5.75),.016,700,False,64,fl(250,212,120),.3,0),
 ('Wings',wings,(-2.7,.15,1.0),(2.7,1.9,5.7),.026,3000,False,512,cwing,.6,.12),('Spots',spots,(-2.4,.4,2.2),(2.4,1.8,5.3),.018,900,False,64,fl(255,240,170),.3,1.),('Spear',spear,(-1.4,-.65,.3),(-.55,-.25,5.35),.018,900,False,128,cspear,.4,0),('Crystal',crystal,(-1.3,-1.0,2.4),(.5,-.25,5.9),.018,500,False,64,fl(255,244,170),.2,1.),('Eyes',eyes,(-.3,-.5,4.6),(.3,-.33,4.8),.008,220,False,64,fl(255,220,110),.2,1.)]
