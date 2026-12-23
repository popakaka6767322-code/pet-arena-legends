# Лунный единорог: спиральный рог, грива и хвост из лунной воды, полумесяцы на боках, серебряные копыта
from sdf import *
from props import flat_
F_=[(.45,-.85,3.5),(.52,-.5,2.5),(.52,-.7,1.5),(.52,-.64,.72),(.52,-.9,.1)]; B_=[(.44,1.6,3.6),(.58,1.15,2.6),(.55,1.9,1.65),(.55,1.72,.72),(.55,1.48,.1)]
HC=A(0,-2.15,6.0); NK=spline([(0,-.9,4.0),(0,-1.35,4.75),(0,-1.75,5.5),(0,-2.05,6.0)],9)
def head(p):
    q=p-HC; d=ell(q,(0,.05,.02),(.38,.48,.44)); d=su(d,ell(q,(.16,-.12,-.16),(.2,.36,.28)),.1); d=su(d,cone(q,(0,-.2,-.05),(0,-1.18,-.52),.32,.2),.16); d=su(d,ell(q,(0,-1.25,-.58),(.19,.2,.18)),.1); d=su(d,cone(q,(.13,-.42,.13),(.33,-.05,.2),.07,.09),.07)
    d=ss(d,ell(q,(.31,-.27,.0),(.1,.15,.085),(0,-14,18)),.04); d=ss(d,ell(q,(.13,-1.38,-.5),(.05,.07,.05),(20,0,-20)),.025); d=ss(d,ell(q,(0,-1.25,-.72),(.2,.24,.02),(-22,0,0)),.02)
    e=blade(q,(.2,.12,.3),(.34,.18,.92),.17,.1,(.3,-1,.1),.02); return su(d,ss(e,blade(q,(.23,.03,.36),(.34,.1,.82),.09,.07,(.3,-1,.1)),.03),.06)
def body(p0):
    p=sym(p0); d=ell(p,(0,-.65,3.65),(.78,1.02,.94)); d=su(d,cone(p,(0,0,3.68),(0,1.35,3.75),.74,.66),.35); d=su(d,ell(p,(0,1.55,3.78),(.72,.82,.78)),.3); d=su(d,ell(p,(.3,-1.35,3.7),(.36,.36,.46)),.2)
    d=su(d,chain(p,[(*c,r) for c,r in zip(NK,np.linspace(.7,.34,9))],.12),.25); d=su(d,ell(p,(0,-1.2,4.6),(.3,.5,.7),(25,0,0)),.2); d=su(d,head(p),.12)
    d=su(d,chain(p,[(*F_[0],.5),(.52,-.55,2.5,.31),(.52,-.7,1.55,.2),(.52,-.64,.78,.155),(.52,-.78,.34,.2)]),.2); d=su(d,chain(p,[(*B_[0],.62),(.58,1.15,2.6,.42),(.55,1.9,1.68,.215),(.55,1.72,.78,.16),(.55,1.58,.34,.2)]),.2); return np.maximum(d,.14-p0[...,2])
def silver(p0):   # копыта, нагрудник, венчик у рога
    p=sym(p0); d=np.full(p.shape[:-1],9.)
    for x,y in ((.52,-.84),(.55,1.52)): d=np.minimum(d,np.maximum(cone(p,(x,y+.02,.4),(x,y-.08,.0),.2,.3),-p0[...,2]))
    c,n=A(0,-1.28,4.42),A(0,-.5,.87); q=p-c; h=q@n; e=np.linalg.norm(q-h[...,None]*n,axis=-1); d=np.minimum(d,np.hypot(e-.66,h)-.07); d=np.minimum(d,np.hypot(e-.74,h+.16)-.045)
    m=p-A(0,-1.9,3.95); r=np.hypot(m[...,0],m[...,2]); d=np.minimum(d,np.maximum(np.maximum(r-.3,.24-np.hypot(m[...,0],m[...,2]-.13)),np.abs(m[...,1])-.06)); return np.minimum(d,np.abs(np.hypot(np.linalg.norm((p-HC-A(0,-.33,.36))*A(1,1,1)*1.0,axis=-1)-.0,0)-.0)-.13)
HO,HT=HC+A(0,-.33,.36),HC+A(0,-1.15,2.1)
def horn(p):
    u=HT-HO; L=np.linalg.norm(u); u/=L; q=p-HO; y=q@u; s=np.cross(u,A(1,0,0)); a=np.arctan2(q@s,q[...,0]); r=np.linalg.norm(q-y[...,None]*u,axis=-1); w=.135*(1-np.clip(y/L,0,1))+.004; return np.maximum(r-w*(1+.2*np.sin(a+y*11)),np.maximum(-y,y-L))*.7
g_=np.random.RandomState(9); MN=[]
for i in range(9):   # грива по шее: длинные пряди на левую сторону и вверх
    c=NK[i]+A(0,.8,.6)*(.62-.36*i/8)*.85
    for k in range(3): L=1.75*g_.uniform(.8,1.15)*(1 if i<7 else .75); s=(.62,.2,-.25)[k]; MN.append((c+A(.08*s,0,0),c+A(s*L*.6,.6*L+.12*k,(-.6+.45*k)*L),.36,.15,A(.4,.5,.8),.012,.25))
for x in (-.12,.02,.14): MN.append((HC+A(x,-.08,.42),HC+A(x*2.6+.1,-.72,.14-.2*abs(x)),.15,.07,A(x,-.5,1),.012,.12))
def mane(p): return blades(p,MN,.05)
TP=spline([(0,2.25,4.15),(0,2.95,4.35),(0,3.65,3.75),(0,3.95,2.6),(0,4.35,1.45)],14); TL=[]
for i in range(13):
    for k in range(3 if i>1 else 2): v=TP[min(i+3,13)]-TP[i]; v/=np.linalg.norm(v); a=k*2.1+i*.8; o=A(cos(a),.4*sin(a),sin(a)*.6); L=(1.0+.35*sin(i*.24))*g_.uniform(.8,1.1); TL.append((TP[i],TP[i]+v*L+o*.3,.27-.004*i,.15,o+A(.01,0,0),.012,.12))
def tail(p): return blades(p,TL,.06)
FT=[(A(x+.16*sin(a),y-.13*cos(a),.72),A(x+.34*sin(a),y-.32*cos(a),.2),.15,.08,A(sin(a),-cos(a),.2),.012,.05) for x,y in ((.52,-.7),(.55,1.64),(-.52,-.7),(-.55,1.64)) for a in np.arange(7)*.9]
def feath(p): return blades(p,FT,.03)
def moons(p0):   # полумесяцы и капли на боках
    p=sym(p0); y,z=p[...,1],p[...,2]; d=np.full(y.shape,9.)
    for a,b,s in ((1.6,3.95,.36),(-.62,3.75,.3)): d=np.minimum(d,np.maximum(np.hypot(y-a,z-b)-s,s*.86-np.hypot(y-a+.17,z-b-.06)))
    for a,b in ((.35,3.95),(.62,3.6),(.12,3.5),(2.1,3.45),(1.15,3.4)): d=np.minimum(d,np.hypot(y-a,z-b)-.06)
    return np.maximum(np.maximum(d,body(p0)-.02),np.maximum(-body(p0)-.05,.2-p[...,0]))
def eyes(p0): return ell(sym(p0)-HC,(.3,-.27,.0),(.05,.1,.045),(0,-14,18))
def cbody(p0):
    c,N,ao,cv=paintbase(body,p0,C(196,208,236),C(240,246,255),C(126,132,188),C(255,255,255),C(76,80,140),(6,2.4,5),.16); p=sym(p0); q=p-HC; c=mix(c,C(96,112,186),st(2.3,.6,p[...,2])*.75); c=mix(c,C(120,128,186),inside(ell(q,(0,-1.28,-.58),(.26,.3,.24)),.12)*.7); c=mix(c,C(56,58,116),inside(ell(q,(.32,-.27,.0),(.08,.2,.11),(0,-14,18)),.02)*.85); return mix(c,C(210,160,206),inside(blade(q,(.23,.03,.36),(.34,.1,.82),.1,.09,(.3,-1,.1)),.02)*.6)
def water(t): return mix(mix(np.broadcast_to(C(46,70,170),t.shape+(3,)).copy(),C(70,160,232),st(.05,.55,t)),C(206,250,255),st(.55,1,t))
def cman(p): return water(along(p,MN))*(.8+.35*noise(p*A(6,6,6),4))[...,None]
def ctai(p): return water(st(2.2,4.9,p[...,1]+.35*(4-p[...,2]))*.6+.4*along(p,TL))*(.8+.35*noise(p*A(6,6,6),4))[...,None]
def cfe(p): return mix(np.broadcast_to(C(120,150,220),p.shape).copy(),C(214,244,255),st(.7,.2,p[...,2]))
def csil(p0): return paintbase(silver,p0,C(150,160,196),C(230,238,252),C(90,94,140),C(255,255,255),C(48,50,90),(5,5,5),.2)[0]
PARTS=[('Body',body,(-1.7,-3.8,0),(1.7,2.7,7.2),.044,8400,False,1024,cbody,.55,0),('Silver',silver,(-1.0,-2.7,-.02),(1.0,2.0,6.6),.03,1500,False,128,csil,.25,0),('Horn',horn,(-.25,-3.5,6.2),(.25,-2.2,8.2),.016,900,False,64,lambda p: mix(np.broadcast_to(C(170,220,255),p.shape).copy(),C(255,255,255),st(6.6,7.8,p[...,2])),.2,1.),
 ('Mane',mane,(-1.0,-3.2,2.8),(1.5,1.2,7.2),.032,2600,False,256,cman,.35,.3),('TailHair',tail,(-1.0,2.0,.2),(1.0,5.4,5.0),.036,2200,False,256,ctai,.35,.3),('Feathers',feath,(-1.0,-1.2,.05),(1.0,2.1,.85),.026,900,False,64,cfe,.7,0),('Moons',moons,(-1.0,-1.1,3.2),(1.0,2.4,4.5),.024,700,False,64,flat_((150,226,255)),.3,1.),('Eyes',eyes,(-.45,-2.6,5.85),(.45,-2.2,6.2),.012,160,False,64,flat_((170,240,255)),.3,1.)]
