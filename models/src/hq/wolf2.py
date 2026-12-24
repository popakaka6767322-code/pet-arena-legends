# Пепельный волк, подробная лепка. Скелет и движения прежние, поэтому опорные точки те же, что в wolf.py
from hikit import *
import wolf as W1
from wolf import PV,HS,FL,hd,TOES,MANE,flames_items
def mouth(p): return np.maximum(blade(p,(0,-2.6,3.86),(0,-4.1,3.75),.6,.085,(0,0,1),.5),np.abs(p[...,0])-.8)
def head(p):
    h=ell(p,(0,-2.2,4.25),(.5,.6,.43)); h=su(h,ell(p,(.31,-2.3,4.02),(.27,.42,.36)),.12)                      # череп, скулы
    h=su(h,cone(p,(0,-2.5,4.17),(0,-3.42,4.08),.34,.19),.12); h=su(h,cone(p,(.17,-2.66,3.99),(.13,-3.36,3.95),.22,.175),.06)   # спинка носа, губы
    h=su(h,cone(p,(.06,-2.95,4.33),(.45,-2.52,4.5),.105,.09),.05); h=su(h,ell(p,(0,-2.5,4.52),(.17,.42,.13)),.12)         # брови, лоб
    h=su(h,cone(p,(.23,-2.62,4.05),(.42,-2.12,3.93),.1,.16),.08)                                                  # скуловая кость
    j=su(cone(p,(0,-2.45,3.76),(0,-3.24,3.61),.31,.17),cone(p,(.13,-2.5,3.74),(.1,-3.2,3.63),.2,.13),.08); h=su(h,j,.07)
    h=ss(h,mouth(p),.025); h=su(h,su(cone(p,(0,-2.72,3.72),(0,-3.2,3.71),.14,.1),cone(p,(0,-3.2,3.71),(0,-3.34,3.69),.1,.06),.05),.02)     # пасть и язык
    h=ss(h,ell(p,(.31,-2.83,4.29),(.15,.13,.06),(0,-36,28)),.035); h=su(h,ell(p,(0,-3.57,4.12),(.15,.12,.115)),.035)       # глазницы, нос
    h=ss(h,ell(p,(.07,-3.665,4.095),(.035,.05,.03),(0,30,20)),.02); h=ss(h,cone(p,(0,-3.7,4.08),(0,-3.6,3.98),.012,.012),.02)
    for k in range(4): h=su(h,chain(p,[(.03,-2.98-.12*k,4.27-.015*k,.018),(.13,-3.0-.12*k,4.17-.012*k,.03),(.17,-2.93-.12*k,4.06,.014)],.03),.035)  # складки оскала
    e=blade(p,(.34,-2.0,4.43),(.74,-1.52,5.36),.34,.16,(.35,-1,.1)); e=ss(e,blade(p,(.37,-2.17,4.56),(.7,-1.68,5.2),.2,.12,(.35,-1,.1)),.04)
    return su(h,e,.08)
RUFF=[]                                                      # баки, грудь, локти, штаны, живот: крупные клочья силуэта
_g=np.random.RandomState(12)
for j,(y,z,x,L) in enumerate([(-2.55,3.72,.42,.62),(-2.42,3.95,.6,.78),(-2.2,3.62,.5,.8),(-2.12,4.2,.62,.85),(-2.0,3.86,.62,.95)]): RUFF.append((A(x-.12,y,z),A(x+.34*L,y+.72*L,z-.5*L),.2,.09,A(1,-.4,.2),.012,.06))
for y,z,x,L in [(-1.78,3.2,0,.8),(-1.72,3.05,.26,.85),(-1.62,2.75,.0,.9),(-1.55,2.62,.3,.85),(-1.42,2.3,.14,.8),(-1.3,2.05,.36,.62),(-1.25,1.95,.0,.6)]: RUFF.append((A(x,y+.14,z+.12),A(x*1.25,y-.1,z-.72*L),.23,.12,A(x,-1,0),.012,.05))
for y,z,x,L in [(-.3,2.05,.8,.62),(-.38,1.7,.82,.5),(-.46,1.42,.82,.42),(1.78,2.35,.86,.8),(1.86,1.95,.84,.66),(2.1,1.55,.76,.5),(2.2,1.3,.74,.4)]: RUFF.append((A(x-.1,y,z),A(x+.05,y+.75*L,z-.62*L),.19,.09,A(1,0,.1),.012,.03))
for y in np.linspace(-.3,1.1,5): RUFF.append((A(.16,y,2.2+.2*st(-.2,1,y)),A(.2,y+.62,1.86+.2*st(-.2,1,y)),.2,.11,A(.4,0,-1),.012,0))
TAIL=[(A(.0,2.6,2.85),A(0,3.7,3.12),.3,.18,A(0,0,1)),(A(.18,2.7,2.7),A(.46,3.65,2.7),.27,.14,A(1,0,.3)),(A(.1,2.75,2.55),A(.2,3.75,2.2),.27,.15,A(.5,0,-1)),(A(0,2.7,2.45),A(0,3.5,2.0),.24,.14,A(0,0,-1))]
def torso(p):
    d=ell(p,(0,-.55,2.74),(.82,1.22,1.0)); d=su(d,ell(p,(0,-1.25,2.62),(.42,.5,.72)),.22); d=su(d,ell(p,(0,-.62,3.5),(.4,.85,.4)),.28)  # рёбра, грудина, холка
    d=su(d,cone(p,(0,-.1,2.95),(0,1.5,2.98),.64,.5),.35); d=su(d,ell(p,(0,1.6,2.82),(.58,.72,.66)),.25)      # поясница, таз
    d=su(d,cone(p,(0,-1.0,3.35),(0,-1.95,4.04),.74,.5),.28)
    d=su(d,ell(p,(.5,-.72,2.95),(.36,.56,.86),(-18,0,0)),.1); d=su(d,ell(p,(.7,-.32,2.32),(.25,.4,.56),(20,0,0)),.09)   # лопатка, плечо
    d=su(d,ell(p,(.46,1.42,2.62),(.42,.66,.84),(12,0,0)),.12); d=su(d,ell(p,(.66,1.25,2.05),(.27,.44,.52),(-14,0,0)),.1); return d
def limbs(p):
    f=chain(p,[(.72,-.5,2.1,.36),(.77,-.46,1.8,.3),(.77,-.7,1.05,.175),(.77,-.76,.88,.19),(.76,-.9,.42,.17),(.75,-1.0,.24,.24)],.09); f=su(f,cone(p,(.86,-.5,1.78),(.8,-.7,1.15),.17,.08),.07)
    b=chain(p,[(.68,1.25,1.95,.4),(.75,1.12,1.72,.3),(.74,1.72,1.3,.2),(.73,2.1,1.12,.165),(.73,2.02,.7,.145),(.74,1.92,.36,.165),(.74,1.8,.24,.24)],.09); b=su(b,cone(p,(.73,1.9,1.55),(.73,2.2,1.16),.06,.1),.09)
    return f,b
def feet(p):
    d=np.full(p.shape[:-1],9.)
    for y in (0,2.82):
        d=np.minimum(d,ell(p,(.74,-1.08+y,.26),(.33,.42,.25)))
        for dx,ty in TOES: d=su(d,su(ell(p,(.74+dx*1.12,ty+y+.05,.25),(.1,.17,.17)),ell(p,(.74+dx*1.2,ty+y-.09,.15),(.1,.16,.13)),.05),.028)
    return d
def body(p0):
    p=sym(p0); d=torso(p); d=su(d,head(hd(p))*HS,.13); f,b=limbs(p); d=su(su(d,f,.14),b,.14); d=su(d,feet(p),.07)
    d=su(d,chain(p,[(0,2.1,2.98,.28),(0,2.75,2.74,.3),(0,3.3,2.7,.2)]),.2)
    d=spikes(d,p,MANE,.045); d=spikes(d,p,RUFF,.05); d=spikes(d,p,TAIL,.06); return np.maximum(d,.0-p0[...,2])
def flow(p):
    s=np.sign(p[:,0]+1e-9); q=sym(p); y,z=q[:,1],q[:,2]; h=hd(q); f=np.broadcast_to(A(0,1,-.38),p.shape).copy()
    def to(v,w): nonlocal f; f=f+(v-f)*w[:,None]
    to(np.broadcast_to(A(.05,.42,-1),p.shape),st(2.2,1.6,z)); to(np.broadcast_to(A(.12,-.05,-1),p.shape),st(-1.0,-1.5,y)*st(3.6,3.1,z)); to(np.broadcast_to(A(.45,.8,-.45),p.shape),st(-.9,-1.4,y)*st(3.1,3.5,z))
    to(np.broadcast_to(A(0,1,.12),p.shape),st(2.2,2.6,y)*st(1.7,2.1,z)); n=h-A(0,-3.75,4.12); n=n/np.linalg.norm(n,axis=1,keepdims=True)*A(1.1,1,1); to(n,st(-1.75,-2.2,h[:,1])*st(3.3,3.5,z))
    f[:,0]*=s; return f/np.maximum(np.linalg.norm(f,axis=1,keepdims=True),1e-6)
def lava(p0):    # где вместо шерсти обугленная корка с раскалёнными трещинами
    p=sym(p0); z=p[:,2]; n=noise(p0*1.5,21); leg=st(1.35,.75,z+.5*(n-.5)); sh=inside(ell(p,(.86,-.62,2.55),(.42,.42,.62)),.14)*st(.38,.55,n); hp=inside(ell(p,(.84,1.35,2.45),(.36,.42,.6)),.14)*st(.36,.52,n)
    return np.clip(np.maximum.reduce([leg,sh,hp]),0,1)*st(4.0,3.4,z)
def bare(p0): h=hd(sym(p0)); return np.clip(np.maximum(inside(ell(h,(0,-3.5,4.05),(.3,.42,.4)),.1),inside(np.where(h[:,1]<-2.45,mouth(h)-.03,9),.04)),0,1)*st(3.0,3.4,p0[:,2])   # нос, губы, пасть
def cellid(p,seed):
    i=np.floor(p); F1=np.full(len(p),9.); F2=F1.copy(); R_=np.zeros(len(p))
    for x in (-1,0,1):
        for y in (-1,0,1):
            for z in (-1,0,1):
                c=i+A(x,y,z); q=c+np.stack([h3(c,seed+k) for k in (1,2,3)],-1); d=np.linalg.norm(p-q,axis=-1); n=d<F1; F2=np.where(n,F1,np.minimum(F2,d)); R_=np.where(n,h3(c,seed+9),R_); F1=np.minimum(F1,d)
    return F2-F1,R_
def detail(V,F,N,h):
    p=V; m=lava(p); b=bare(p); hp=hd(sym(p)); onhead=st(-1.9,-2.3,hp[:,1])*st(3.3,3.5,p[:,2]); fur=(1-m)*(1-b)
    def r(q): h_=hd(sym(q)); o=st(-1.9,-2.4,h_[:,1])*st(3.3,3.5,q[:,2]); leg=st(2.1,1.3,q[:,2]); return .15-.085*o-.055*leg
    i,R_=scatter(V,F,r,5,lambda q:np.where((1-lava(q))*(1-bare(q))>.25,1.,0.)); H,T,I,B=tufts(V,N,i,R_,flow,6,long=4.2,wide=.88,k=12)
    amp=(.088-.058*onhead-.035*st(2.1,1.3,p[:,2]))*fur; s=lic(p,flow,A(17,17,17),3); s2=lic(p,flow,A(34,34,34),4,n=6,step=.03)
    q=p*2.1+noise(p*3,9)[:,None]*.5; k,cr=cellid(q,11); k2,_=cellid(p*5.5,15); w=st(.0,.2,k); plate=(.05*w*(.65+.35*cr)+.01*st(0,.2,k2)+.012*noise(p*14,8))*m
    skin=b*.006*(noise(p*46,2)-.5); D=H*amp+fur*(.022*(s-.5)+.01*(s2-.5))*(1-.35*onhead)+plate-.03*m+skin
    return D,dict(H=H,T=T,I=I,B=B,s=s,s2=s2,m=m,b=b,k=k,k2=k2,cr=cr,fur=fur,hp=hp,head=onhead)
def color(V,N,n,cv,c2,X):
    p=sym(V); x,y,z=p.T; hp=X['hp']; hx,hy,hz=hp.T; m,b,T,s=X['m'],X['b'],X['T'],X['s']; big=noise(V*1.2,8); rnd=np.random.default_rng(3).random(100000)[X['I']]
    top=st(-.1,.75,N[:,2]); c=np.broadcast_to(C(104,92,104),p.shape).copy(); c=mix(c,C(62,52,66),top*.75); c=mix(c,C(168,152,150),st(-.15,-.8,N[:,2])*.55)                      # спина тёмная, живот светлый
    c=mix(c,C(184,170,166),inside(ell(p,(0,-1.75,2.7),(.55,.7,1.0)),.25)*.85); c=mix(c,C(48,38,50),st(.4,.1,x)*st(3.1,3.6,z)*st(-2.2,-1.6,y)*.7)                          # манишка, ремень по хребту
    c=mix(c,C(56,46,58),inside(ell(hp,(0,-2.75,4.62),(.26,1.3,.36)),.12)*.85*X['head']); c=mix(c,C(206,192,184),inside(ell(hp,(.4,-2.7,3.8),(.3,.9,.27)),.1)*.85*X['head']); c=mix(c,C(210,196,188),inside(ell(hp,(.22,-2.72,4.53),(.16,.12,.07),(0,-25,30)),.04)*.85)
    c=mix(c,C(40,32,42),st(3.2,3.75,y)*.5)
    t=np.where(X['I']>=0,T,.35); c=c*(.5+.62*t+.34*(rnd-.5))[:,None]; c=mix(c,C(226,210,200),st(.72,1,t)*.34*X['fur']); c=c*(.64+.72*s)[:,None]*(.86+.28*X['s2'])[:,None]*(.8+.4*X['B'])[:,None]*(1.05+.34*big)[:,None]
    c=mix(c,C(34,24,40),st(-.02,-.5,cv)*.6); c=mix(c,C(236,220,208),st(.1,.7,cv)*.4*X['fur'])
    f=np.clip(W1.flames(V),0,None); glow=np.exp(-(f/.2)**2)*(.35+.65*s); c=mix(c,C(214,66,22),glow*.55); c=mix(c,C(255,186,84),np.exp(-(f/.09)**2)*.7)
    k=X['k']; crust=mix(np.broadcast_to(C(44,38,46),p.shape).copy(),C(118,104,108),st(.2,.75,k)*(.35+.65*X['cr'])); crust=crust*(.75+.5*noise(V*9,12))[:,None]; crust=mix(crust,C(176,160,156),st(.12,.6,cv)*.55); c=mix(c,crust,st(.3,.62,m))
    hot=st(.17,.03,k)*st(.35,.7,m)*(.55+.45*st(.3,.6,noise(V*2.3,31))); halo=st(.42,.05,k)*st(.3,.75,m); c=mix(c,C(176,44,16),halo*.7); c=mix(c,C(255,118,26),hot); c=mix(c,C(255,226,130),st(.07,.0,k)*st(.5,.8,m))
    em=np.maximum(hot,.25*halo); em=np.maximum(em,.55*np.exp(-(f/.1)**2))
    lip=inside(np.where(hy<-2.4,mouth(hp)-.02,9),.02)*st(-2.3,-2.5,hy); c=mix(c,C(58,30,36),b*.75); c=mix(c,C(128,34,36),lip); tongue=st(.03,-.02,np.minimum(cone(hp,(0,-2.72,3.72),(0,-3.2,3.71),.14,.1),cone(hp,(0,-3.2,3.71),(0,-3.34,3.69),.1,.06))-.01); c=mix(c,C(206,82,78),tongue); throat=lip*st(-3.0,-2.6,hy)*st(.3,.12,hx); c=mix(c,C(60,14,18),lip*st(.16,.3,hx)*.8); c=mix(c,C(255,120,36),throat*.85); em=np.maximum(em,throat*.7)
    nose=inside(ell(hp,(0,-3.58,4.11),(.155,.13,.12)),.012); c=mix(c,C(26,20,26),nose); socket=inside(ell(hp,(.31,-2.83,4.29),(.225,.17,.115),(0,-32,28)),.02); c=mix(c,C(20,13,20),socket*.94); c=mix(c,C(150,62,40),inside(blade(hp,(.37,-2.17,4.56),(.7,-1.68,5.2),.21,.14,(.35,-1,.1)),.03)*.75)
    c=mix(c,C(20,16,20),st(.03,.0,z)*.4); ro=.86-.12*T*X['fur']-.18*st(.3,.7,m)*st(.2,.6,k); ro=ro+(.22-ro)*np.maximum(nose,np.maximum(lip,tongue)*.8); return c,ro,np.zeros(len(p)),em
def flames(p0): return W1.flames(p0)
def dflames(V,F,N,h):
    p=sym(V); t=np.full(len(p),9.); D=t.copy(); X_=np.zeros(len(p))
    for it in FL:
        a,b=it[0],it[1]; u=b-a; L=np.linalg.norm(u); d=blade(p,*it); q=np.clip((p-a)@u/(u@u),0,1); nr=d<D; t=np.where(nr,q,t); X_=np.where(nr,((p-a)@(np.cross(u/L,it[4]/np.linalg.norm(it[4]))))/it[2],X_); D=np.minimum(D,d)
    g=np.sin(X_*7+t*5+2*noise(V*2,3))*.5+.5; return .03*(g-.5)*(1-t*.6),dict(t=t,g=g,X=X_)
def cflames(V,N,n,cv,c2,X):
    t=np.clip(X['t']*1.05+.3*(X['g']-.5)*(1-X['t'])+.16*(noise(V*A(6,6,2.5),4)-.5),0,1.05); c=mix(mix(mix(np.broadcast_to(C(255,244,176),V.shape),C(255,186,52),st(.0,.22,t)),C(246,92,18),st(.2,.55,t)),C(150,22,16),st(.55,1.02,t)); c=mix(c,C(255,226,140),st(.05,.5,cv)*.35*(1-t)); return c,np.full(len(V),.6),np.zeros(len(V)),1-.62*st(.2,1,t)
SH=[(a+A(-.34,.08,-.22),b,w*.92) for a,b,w in W1.SH]
def shards(p0):
    p=sym(p0); d=np.full(p.shape[:-1],9.)
    for a,b,w in SH: d=np.minimum(d,blade(p,a,b,w,w*.7,(0,.3,1),.01))
    return d
def dshards(V,F,N,h):
    p=sym(V); t=np.full(len(p),9.); D=t.copy()
    for a,b,w in SH: u=b-a; d=blade(p,a,b,w,w*.7,(0,.3,1),.01); t=np.where(d<D,np.clip((p-a)@u/(u@u),0,1),t); D=np.minimum(D,d)
    k,cr=cellid(V*A(3.4,3.4,1.8),41); return (-.03*(1-st(0,.16,k))+.028*(cr-.5)+.008*noise(V*18,3))*st(1,.55,t),dict(t=t,k=k,cr=cr)
def cshards(V,N,n,cv,c2,X):
    t=X['t']; c=mix(np.broadcast_to(C(30,24,40),V.shape).copy(),C(104,88,132),(.35*X['cr']+.65*st(.2,1,t))*.8); c=mix(c,C(206,190,226),st(.08,.6,cv)*.7); e=st(.12,.02,X['k'])*st(.75,.2,t); c=mix(c,C(255,110,30),e); base=st(.42,.2,t); c=mix(c,C(150,40,18),base*.45); return c,.24+.2*X['cr'],np.full(len(V),.15),np.maximum(e*.9,base*.12)
TEETH=[((.225,-3.33,3.9),(.24,-3.4,3.58),.066),((.275,-3.2,3.88),(.29,-3.23,3.68),.05),((.3,-3.02,3.89),(.315,-3.03,3.72),.046),((.315,-2.86,3.9),(.325,-2.86,3.75),.044),((.15,-3.17,3.62),(.16,-3.23,3.86),.052),((.135,-3.5,3.86),(.14,-3.55,3.73),.036),((.05,-3.55,3.86),(.052,-3.6,3.73),.036),((.22,-3.07,3.66),(.228,-3.09,3.84),.042),((.25,-2.9,3.68),(.255,-2.91,3.83),.038)]
def bone(p0):
    p=sym(p0); d=np.full(p.shape[:-1],9.); ph=hd(p)
    for a,b,r in TEETH: d=np.minimum(d,cone(ph,a,b,r,.006)*HS)
    for y in (0,2.82):
        for dx,ty in TOES: X=.74+dx*1.2; d=np.minimum(d,chain(p,[(X,ty+y-.16,.2,.066),(X,ty+y-.3,.17,.05),(X,ty+y-.42,.03,.008)],.03))
    return d
def dbone(V,F,N,h): return .006*(lic(V,lambda q:np.broadcast_to(A(0,-.3,-1.),q.shape),A(30,30,30),5,n=5,step=.03)-.5),{}
def cbone(V,N,n,cv,c2,X):
    z=V[:,2]; g=noise(V*A(20,20,5),3); c=mix(np.broadcast_to(C(236,222,190),V.shape).copy(),C(150,104,62),np.clip(st(3.72,3.9,hd(sym(V))[:,2])+.5*(g-.5),0,1)*.55); k=mix(np.broadcast_to(C(34,27,32),V.shape).copy(),C(136,118,112),st(.05,.3,z)*.5+.3*g); return np.where((z<1)[:,None],k,c),np.where(z<1,.3,.35),np.zeros(len(V)),np.zeros(len(V))
def eyes(p0): return ell(hd(sym(p0)),(.3,-2.8,4.28),(.15,.085,.056),(0,-36,28))*HS
def deyes(V,F,N,h): return np.zeros(len(V)),{}
def ceyes(V,N,n,cv,c2,X):
    p=hd(sym(V)); q=(p-A(.315,-2.86,4.275)); r=np.linalg.norm(q,axis=1); slit=st(.022,.008,np.abs(q[:,0]+.25*q[:,1]))*st(.075,.05,np.abs(q[:,2])); c=mix(mix(np.broadcast_to(C(255,224,120),V.shape).copy(),C(255,128,20),st(.015,.07,r)),C(120,24,8),st(.075,.135,r)); c=mix(c,C(70,14,8),slit); return c,np.full(len(V),.12),np.zeros(len(V)),(1-.9*slit)*(1-.75*st(.08,.13,r))
# имя, форма, границы, шаг лепки, шаг игровой сетки, треугольники, гранёная, сдвиг, цвет, прижать к половине
PARTS=[('Body',body,(-2.2,-4.6,-.1),(2.2,4.4,6.1),.0125,.045,7600,False,detail,color),('Flames',flames,(-1.4,-2.9,1.6),(1.4,5.3,6.0),.014,.04,2100,False,dflames,cflames),
 ('Shards',shards,(-2.1,-1.8,2.4),(2.1,2.7,4.7),.012,.035,560,True,dshards,cshards),('Bone',bone,(-1.2,-4.6,-.05),(1.2,1.7,4.2),.008,.022,900,False,dbone,cbone),('Eyes',eyes,(-.7,-3.4,4.0),(.7,-2.6,4.7),.006,.014,120,False,deyes,ceyes)]
CUTS={'Body':190,'Bone':90}
def DENSE(n,p):
    if n!='Body': return np.full(len(p),{'Eyes':2.,'Bone':1.05,'Flames':.72,'Shards':.9}[n])
    h=hd(sym(p)); return 1+.55*st(-1.8,-2.3,h[:,1])*st(3.2,3.5,p[:,2])-.6*st(.0,-.04,flames(p))-.35*st(2.1,1.9,p[:,2])*st(.45,.3,np.abs(p[:,0]))
NAME='wolf'
