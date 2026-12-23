# Джинн руин: могучее тело из грозовой синевы, вместо ног вихрь песка и ветра, тюрбан с самоцветом, золотые наручи
from sdf import *
from props import flat_
SH,EL,WR,HA=(.98,.04,4.28),(1.5,.26,3.5),(1.62,-.3,2.92),(1.64,-.52,2.74)
def torso(p):
    d=ell(p,(0,.06,2.78),(.44,.34,.3)); d=su(d,cone(p,(0,.06,2.9),(0,.06,3.5),.38,.5),.16); d=su(d,ell(p,(0,.02,3.98),(.8,.52,.56)),.18); d=su(d,ell(p,(.36,-.36,4.04),(.38,.2,.27),(0,-8,10)),.06)
    for i in range(3): d=su(d,ell(p,(.14,-.3-.012*i,3.52-.21*i),(.14,.1,.1)),.045)
    return su(d,ell(p,(.6,.12,4.42),(.4,.32,.26),(0,24,0)),.14)
def head(p):
    d=ell(p,(0,-.12,5.2),(.42,.46,.46)); d=su(d,ell(p,(0,-.3,4.95),(.32,.3,.27)),.1); d=su(d,ell(p,(0,-.5,4.76),(.13,.1,.1)),.07); d=su(d,cone(p,(0,-.5,5.18),(0,-.68,4.99),.05,.085),.05); d=su(d,ell(p,(.07,-.6,4.98),(.05,.05,.045)),.03)
    d=su(d,cone(p,(.06,-.55,5.28),(.34,-.4,5.36),.07,.05),.05); d=ss(d,ell(p,(.18,-.55,5.17),(.11,.1,.065),(0,-14,10)),.03); d=su(d,ell(p,(.25,-.42,5.02),(.13,.12,.09)),.06); d=ss(d,ell(p,(0,-.6,4.84),(.14,.12,.022)),.02)
    d=su(d,cone(p,(0,.05,4.45),(0,-.06,4.9),.3,.25),.12); return su(d,ss(blade(p,(.38,-.08,5.1),(.74,.14,5.36),.2,.07,(.3,-1,.1),.012),blade(p,(.42,-.12,5.12),(.66,.04,5.29),.1,.05,(.3,-1,.1)),.03),.05)
def hand(p):   # раскрытая ладонь
    d=ell(p,HA,(.14,.16,.17)); 
    for a in (-.13,-.045,.045,.13): d=su(d,chain(p,[(HA[0]+a*.6,HA[1]-.04,HA[2]-.1,.062),(HA[0]+a*1.1,HA[1]-.17,HA[2]-.27,.055),(HA[0]+a*1.2,HA[1]-.2,HA[2]-.43+abs(a)*.5,.038)],.025),.035)
    return su(d,chain(p,[(HA[0]-.1,HA[1]-.08,HA[2],.065),(HA[0]-.25,HA[1]-.2,HA[2]-.1,.055),(HA[0]-.26,HA[1]-.28,HA[2]-.22,.04)],.03),.04)
def body(p0):
    p=sym(p0); d=su(torso(p),head(p),.08); d=su(d,chain(p,[(*SH,.33),(1.24,.16,3.9,.29),(*EL,.21),(1.6,.02,3.26,.24),(*WR,.155),(*HA,.14)],.1),.12); return su(d,hand(p),.05)
TW=spline([(0,.06,2.62),(.02,.12,2.2),(.16,.02,1.75),(-.14,.12,1.3),(.12,.34,.88),(-.04,.62,.52),(.02,.98,.28)],26); TR=np.interp(np.linspace(0,1,26),[0,.18,.5,.8,1],[.47,.52,.38,.22,.03])
def twist(p):   # вихрь: ближайшая точка оси, её радиус и угол вокруг
    D=np.full(p.shape[:-1],9.); K=np.zeros_like(D); Aa=np.zeros_like(D); 
    for i,(a,b) in enumerate(zip(TW,TW[1:])):
        u=b-a; t=np.clip((p-a)@u/(u@u),0,1); q=p-a-t[...,None]*u; r=np.linalg.norm(q,axis=-1); d=r-(TR[i]+(TR[i+1]-TR[i])*t); m=d<D; D=np.where(m,d,D); K=np.where(m,(i+t)/25,K); Aa=np.where(m,np.arctan2(q[...,1],q[...,0]),Aa)
    return D,K,Aa
def helix(turns,ph,lift,w,n=54,a=.03,b=.97):   # лента вокруг вихря
    o=[]
    for t in np.linspace(a,b,n): i=min(24,int(t*25)); f=t*25-i; c=TW[i]+(TW[i+1]-TW[i])*f; r=np.interp(t,np.linspace(0,1,26),TR); g=ph+turns*2*np.pi*t; o.append((*(c+A(cos(g),sin(g),0)*(r+lift)),max(.008,w*min(1,(t-a)/.08,(b-t)/.25)*(.4+r))))
    return o
HX=[helix(2.6,h,-.04,.3) for h in (0,2.1,4.2)]; SWR=[helix(2.6,1.05,.13,.085),helix(2.2,3.6,.2,.06,40,.2,.9)]
def ridges(p): return np.minimum.reduce([chain(p,h,.02) for h in HX])
def smoke(p):
    d,k,a=twist(p); return su(d,ridges(p),.07)-.03*(noise(p*3.2,3)-.5)
WI=[]
for i in range(9):
    k=4+2*i; c=TW[k]; r=TR[k]; a=i*2.4; o=A(cos(a),sin(a),0); s=A(-sin(a),cos(a),0); WI.append((c+o*r*.75,c+o*(r+.34)+s*.55+A(0,0,.12+.05*(i%3)),.26*(r+.35),.12,A(0,0,1)*.7+o*.7,.015,.16))
def wisps(p): return blades(p,WI,.04)
def smokeall(p): return su(smoke(p),wisps(p),.09)
def swirl(p): return np.minimum(chain(p,SWR[0],.01),chain(p,SWR[1],.01))
def turban(p):
    d=np.maximum(ell(p,(0,.0,5.52),(.56,.6,.42)),5.3-p[...,2]-.18*(p[...,1]+.1)); q=p-A(0,.0,5.5)
    for i,(h,r) in enumerate(((-.1,.57),(.06,.55),(.2,.47),(.32,.34))):
        z=h+.18*q[...,0]*(1 if i%2 else -1)+.1*(-q[...,1]); d=su(d,np.hypot(np.hypot(q[...,0],q[...,1])-r,q[...,2]-z)-.115,.02)
    return np.minimum(d,blade(p,(.12,.5,5.42),(.34,1.0,4.62),.3,.09,(.2,1,.3),.03,.1))
def gold(p0):
    p=sym(p0); u=A(*WR)-A(*EL); L=np.linalg.norm(u); u/=L; q=p-A(*EL); h=q@u; r=np.linalg.norm(q-h[...,None]*u,axis=-1); d=np.maximum(np.abs(r-.235+.09*st(.2,.7,h))-.045,np.abs(h-.5)-.2); d=np.minimum(d,np.maximum(np.abs(r-.25+.09*st(.2,.7,h))-.06,np.abs(np.abs(h-.5)-.19)-.035))
    a=A(1.24,.16,3.9); w=A(*EL)-A(*SH); w/=np.linalg.norm(w); q=p-a; h=q@w; r=np.linalg.norm(q-h[...,None]*w,axis=-1); d=np.minimum(d,np.maximum(np.abs(r-.31)-.04,np.abs(h)-.07))
    x,y,z=p[...,0],p[...,1],p[...,2]; b=np.abs(np.hypot(x/.5,(y-.06)/.41)-1)*.42; d=np.minimum(d,np.maximum(b-.06,np.abs(z-2.8)-.14)); d=np.minimum(d,np.maximum(ell(p,(0,-.38,2.8),(.24,.12,.24)),-ell(p,(0,-.52,2.8),(.13,.1,.13))))
    d=np.minimum(d,np.hypot(np.hypot(x-.62,z-4.9)-.1,y+.0)-.028); f=blade(p,(0,-.5,5.62),(0,-.42,6.1),.2,.07,(0,1,.2),.02); d=np.minimum(d,np.maximum(ell(p,(0,-.6,5.6),(.17,.1,.19)),-ell(p,(0,-.72,5.6),(.09,.1,.1)))); d=np.minimum(d,ell(p,(0,-.62,4.42),(.09,.09,.06)))
    c=np.abs(np.hypot(x/.56,(y-.02)/.5)-1)*.5; return np.minimum(d,np.maximum(c-.05,np.abs(z-4.5-.5*(y-.0))-.07))
def gems(p0): p=sym(p0); return np.minimum(np.minimum(ell(p,(0,-.66,5.6),(.1,.09,.12)),ell(p,(0,-.47,2.8),(.13,.1,.13))),ell(p,(0,-.5,4.24),(.09,.08,.12)))
def beard(p): return su(su(cone(p,(0,-.5,4.72),(0,-.62,4.42),.13,.085),cone(p,(0,-.62,4.42),(.0,-.5,4.02),.085,.012),.03),su(chain(sym(p),[(.05,-.62,4.9,.04),(.2,-.58,4.86,.035),(.34,-.5,4.96,.008)],.03),cone(sym(p),(.34,-.18,4.9),(.1,-.48,4.72),.05,.09),.03),.03)
SL=[(A(x,y,2.72),A(x*1.5,y*1.6-.1,2.72-L),w,.07,A(x*.3,y,.2),.04,.1) for x,y,L,w in ((.0,-.42,1.05,.3),(-.26,-.36,.8,.26),(.3,-.34,.72,.26),(.42,.1,.7,.3),(-.42,.12,.75,.3),(.2,.42,.85,.3),(-.2,.42,.8,.3))]
def sash(p0):   # пояс и безрукавка
    v=np.maximum(np.maximum(torso(sym(p0))-.05,-(torso(sym(p0)))-.02),np.maximum(3.05-p0[...,2],p0[...,2]-4.55)); x=np.abs(p0[...,0]); v=np.maximum(v,np.where(p0[...,1]<.1,.36+.12*(4.3-p0[...,2])-x,-9)); v=np.maximum(v,x-.84); return np.minimum(blades(p0,SL,.04),v)
def eyes(p0): return ell(sym(p0),(.18,-.5,5.17),(.09,.075,.055),(0,-14,10))
def cbody(p0):
    c,N,ao,cv=paintbase(body,p0,C(62,122,186),C(120,196,232),C(38,62,132),C(176,232,250),C(26,40,92),(6,6,6),.2,1.3); p=sym(p0); z=p[...,2]; c=mix(c,C(30,44,96),inside(ell(p,(.18,-.55,5.17),(.14,.1,.09),(0,-14,10)),.02)*.8); c=mix(c,C(24,24,44),inside(cone(p,(.06,-.6,5.31),(.36,-.44,5.42),.045,.02),.02)); c=mix(c,C(120,60,110),inside(ell(p,(0,-.6,4.84),(.14,.1,.05)),.02)*.6)
    t=stroke(p[...,0]+.25*p[...,1],z,[(1.0,4.35,1.18,4.05),(1.18,4.05,1.02,3.95),(1.14,4.32,1.3,4.1)]); return mix(c,C(150,240,250),st(.045,.02,t)*(p[...,1]<.2)*.0+st(3.1,2.6,z)*(p[...,0]<.7)*.5)
def csmoke(p): d,k,a=twist(p); w=ridges(p); c=mix(np.broadcast_to(C(84,152,214),p.shape).copy(),C(206,226,222),st(.05,.6,k)); c=mix(c,C(236,208,150),st(.5,1,k)); c=mix(c,C(46,84,160),st(.02,.14,w)*.6*st(1.1,.4,k)); return mix(c,C(250,252,244),st(.03,-.0,w)*.45)*(.88+.24*noise(p*4,5))[...,None]
def ctur(p): c=paintbase(turban,p,C(232,224,206),C(252,248,236),C(170,150,160),C(255,255,248),C(120,96,120),(9,9,9),.16,1.6)[0]; return c
def csash(p0):
    v=blades(p0,SL,.04)>.03; t=along(p0,SL); a=mix(np.broadcast_to(C(214,74,64),p0.shape).copy(),C(120,34,70),st(.2,1,t)); a=mix(a,C(250,206,110),(np.abs(t-.85)<.05)*.9); x=np.abs(p0[...,0]); b=np.broadcast_to(C(96,48,120),p0.shape).copy(); b=mix(b,C(244,196,96),st(.09,.05,x-(.36+.12*(4.3-p0[...,2])))*(p0[...,1]<.1)); b=mix(b,C(244,196,96),st(3.14,3.1,p0[...,2])); return np.where(v[...,None],b,a)*(.76+.4*noise(p0*A(9,9,4),5))[...,None]
PARTS=[('Body',body,(-2.1,-.9,2.0),(2.1,.8,5.8),.031,6200,False,1024,cbody,.55,0),('Smoke',smokeall,(-1.2,-1.0,.15),(1.2,1.5,3.0),.032,3000,False,512,csmoke,.9,0),('Swirl',swirl,(-.9,-.8,.2),(.9,1.2,2.7),.017,1300,False,64,flat_((160,250,255)),.3,1.),('Turban',turban,(-.85,-.9,4.5),(.85,1.2,6.1),.026,1400,False,256,ctur,.8,0),
 ('Gold',gold,(-1.95,-.85,2.5),(1.95,.7,5.95),.021,2400,False,128,lambda p: paintbase(gold,p,C(226,166,66),C(255,220,120),C(150,86,50),C(255,244,180),C(96,48,36),(8,8,8),.14,1.4)[0],.25,0),('Sash',sash,(-1.0,-1.0,1.6),(1.0,1.0,4.7),.026,1700,False,256,csash,.8,0),('Beard',beard,(-.5,-.8,3.95),(.5,0,5.1),.016,500,False,64,lambda p: np.broadcast_to(C(30,30,52),p.shape)*(.7+.7*noise(p*A(14,14,3),2))[...,None],.6,0),
 ('Gems',gems,(-.25,-.85,2.6),(.25,-.3,5.8),.014,360,False,64,flat_((120,255,235)),.2,1.),('Eyes',eyes,(-.35,-.65,5.05),(.35,-.35,5.3),.01,160,False,64,flat_((190,255,255)),.3,1.)]
