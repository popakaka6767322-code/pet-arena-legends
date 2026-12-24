# Гоблин-налётчик: бородавчатая шкура, жилы, ирокез, жилет в стежках, ржавое железо и раскалённый тесак
from mon import *
W1=old("goblin"); from goblin import SH,EL,WR,HA,UR,BW
from goblin import FR,HR,M,W
GR=lambda p: grip(p,HR,A(*WR)*M,.064,.055,.10,UR,3,W*M); W1.handR=lambda p: GR(p)[0]   # правый кулак с пальцами и когтями
from goblin import FLAP,TAIL,LP,blc,scarf,EDGE,BL
MH=[]; g_=np.random.RandomState(5)
for i in range(13):
    t=i/12; b=A(0,-.98+1.0*t,3.70+.16*sin(t*3.0)-.42*t*t); o=A(0,-.35+1.25*t,1.05-.62*t); o/=np.linalg.norm(o); L=.62*(1-.45*abs(t-.4))
    for s in (-1,1): MH.append(strip([b,b+o*L*.55+A(.035*s,.03,0),b+o*L*g_.uniform(.9,1.15)+A(.05*s,.12,0)],(1,0,.0),.12,.035,'lock',8))
def fbody(p0):
    p=sym(p0); d=W1.body0(p0); e=lambda c,r,rot=(0,0,0):ell(p,c,r,rot)
    a,b=A(*SH),A(*EL); u=b-a; d=su(d,cone(p,a+u*.3+A(.0,-.07,0),a+u*.75+A(0,-.05,0),.105,.07),.05); d=su(d,cone(p,a+u*.35+A(.03,.07,0),a+u*.8+A(0,.05,0),.09,.06),.05)      # плечо
    for i in range(3): d=su(d,cone(p,(.10,-.385+.01*i,2.42-.13*i),(.40,-.20,2.50-.14*i),.028,.02),.035)                                                                     # рёбра
    d=su(d,cone(p,(.05,-.33,2.68),(.48,-.18,2.78),.035,.04),.04); d=su(d,cone(p,(.10,-.36,2.74),(.20,-.72,3.0),.04,.035),.05)                                                 # ключица, жила на шее
    for k in range(3): d=su(d,cone(p,(.13,-1.26+.09*k,3.40-.03*k),(.24,-1.10+.06*k,3.46+.005*k),.018,.012),.025)                                                              # морщины носа
    d=su(d,chain(p,[(.24,-1.12,3.14,.03),(.37,-1.0,3.06,.035),(.43,-.88,2.95,.02)],.03),.04); d=ss(d,e((.43,-.62,3.12),(.07,.12,.10)),.06)                                    # складка у рта, впалые щёки
    return np.maximum(np.minimum(d,GR(p0)[1]),.012-p0[...,2])
def body0(p0):   # прежнее тело без гребня
    h=W1.hair; W1.hair=lambda p: np.full(p.shape[:-1],9.); d=W1.body(p0); W1.hair=h; return d
W1.body0=body0
_c=grade(W1.cbody,1.45,1.05,1.05)
def cbody(V):
    h=W1.hair; W1.hair=lambda p: np.full(p.shape[:-1],9.); c=_c(V); W1.hair=h; k=st(.012,.0,nearest(V,MH)[0]); t=nearest(V,MH)[1]; return mix(c,mix(np.broadcast_to(C(60,26,30),V.shape),C(240,74,28),st(.15,.8,t)),k)
wr=lambda V: st(.05,.02,scarf(V)); fl=lambda V: st(.03,.0,nearest(V,FQ)[0]); FQ=mirror([strip([a,(a+b)/2+A(*n)*.03,b],n,w*.95,.03,'leaf',8) for a,b,w,t,n in FLAP[1::2]])+[strip([a,(a+b)/2+A(*n)*.03,b],n,w*.95,.03,'leaf',8) for a,b,w,t,n in FLAP[0::2]]
def cloth0(p0): f=W1.FLAP; W1.FLAP=[(A(0,.1,1.6),A(0,.1,1.5),.02,.02,A(0,-1,0))]; d=W1.cloth(p0); W1.FLAP=f; return d
cc=grade(W1.ccloth,1.35,1.0,1.05)
def wrap(V): p=sym(V); return np.maximum(st(.95,1.0,p[:,0]),st(.9,.85,V[:,2]))*(1-wr(V))
def pcl(V,c,r,m,e):   # край и знак на набедренной повязке
    d,t,x,i=nearest(V,FQ); k=st(.012,.0,d); q=mix(np.broadcast_to(C(150,40,34),V.shape),C(60,26,28),st(.5,1,t)); q=mix(q,C(226,176,96),st(.80,.86,np.abs(x))*.8); s=(V[:,1]<0)*(np.abs(V[:,0])<.25)*st(.030,.018,stroke(V[:,0],V[:,2],[(-.08,1.28,0,1.44),(0,1.44,.08,1.28),(0,1.44,0,1.0),(-.10,1.13,.10,1.13)])); q=mix(q,C(240,210,150),s); l=.55+.75*c.mean(1)/max(c.mean(),.05)*.5; return mix(c,q*l[:,None],k),r,m,e
def cmetal(V): return grade(W1.cmetal,1.25,1.1,1.0)(V)
def pmet(V,c,r,m,e): a,b,cc_=blc(V); s=W1.poly(a,b,BL); k=(np.abs(cc_)<.08)&(s<.02)&(a>0); f=st(.05,.02,-s)*k*(b>.04*a)*st(.3,.5,S.c0*0+.5); rn=np.where(k,stroke(a,b,[(.2,0,.32,.08),(.32,.08,.44,0),(.44,0,.56,.08),(.7,.1,.7,-.04),(.7,.03,.84,.1),(.98,.14,.98,-.02),(.9,.06,1.06,.06)]),9); g=np.maximum(f*.35,st(.03,.012,rn)); return mix(c,C(255,150,40),g*.85),r,m*(1-g),e+.95*g
def eyes(p0): return W1.eyes(p0)
PARTS=[part('Body',fbody,(-1.7,-1.65,0),(1.7,.75,4.6),.0095,5400,cbody,(None,hide(16,.007,.52,3.4,kd=.55)),(lambda V:st(.012,.0,nearest(V,MH)[0]),strips(MH,f=13,amp=.014,ro=.6,root=.8,var=.25)),strips=MH,post=clawpaint(GR,(96,78,48),(40,28,20))),
 part('Cloth',cloth0,(-1.6,-1.0,.25),(1.4,1.0,3.15),.009,3000,cc,(None,leather(20,.006,.6,.016)),(lambda V:np.maximum(wr(V),fl(V)),cloth(.03,DOWN,110,.92)),(wrap,cloth(.02,const(1,.3,.2),120,.95)),post=pcl,strips=FQ),
 part('Metal',W1.metal,(-2.0,-2.4,.95),(1.5,.35,3.65),.0085,2300,cmetal,(None,metal(.4,.75,.012,.55,(120,60,30)))  ,post=pmet),
 part('Bone',W1.bone,(-.95,-1.3,0),(1.6,-.2,3.3),.0055,1100,(232,214,170),(None,bone(amp=.003,ks=.8))),
 part('Ember',W1.ember,(-2.0,-2.4,1.0),(.95,.25,3.0),.007,520,W1.cember,(None,glowing(.9,.4))),
 part('Eyes',eyes,(-.45,-1.2,3.2),(.45,-.85,3.55),.0045,200,W1.ceyes,(None,plain(.08,em=.45)))]
CUTS={'Body':150,'Cloth':130,'Metal':150,'Bone':90}
def DENSE(n,p): return 1+.9*st(2.75,2.95,p[:,2])*st(-.5,-.7,p[:,1]) if n=='Body' else np.full(len(p),{'Eyes':2.,'Ember':.7,'Bone':.8}.get(n,.85))
NAME='goblin'; GLOW=('Ember','Eyes')
