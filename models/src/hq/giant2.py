# Ледяной великан: синяя кожа в морозных узорах, накидка из шкур, ледяная борода и венец, глыба льда на древке
from human import *
W1=old('giant'); from giant import SH,EL,WR,HA,LG,HC,FR,CB
SCALE=1.25; U=.70; H_=A(0,-.40,5.66); hq=lambda p:(p-H_)/U
def bod(p,only='tal'): return body(p,(1.18,.06,4.72),EL,WR,LG[0],LG[1],(.72,.10,.40),(0,.0,4.95),r=1.85,male=1.,waist=1.12,arm=1.12,leg=1.12,only=only)
FK=dict(up=.056,tilt=.30)
def fbody(p0):
    p=sym(p0); d=bod(p); d=su(d,ell(p,(0,-.30,3.35),(.74,.52,.50)),.22); d=su(d,face(hq(p),male=1.5,nose=2.4,ear='human',jaw=1.5,**FK)*U,.12); q=hq(p)      # живот, голова
    d=su(d,chain(q,[(.02,-.76,.17,.09),(.26,-.80,.22,.115),(.50,-.62,.24,.09),(.62,-.40,.18,.05)],.04)*U,.05); d=su(d,cone(q,(.05,-.70,.42),(.40,-.62,.46),.05,.04)*U,.05); d=su(d,cone(q,(.12,-.80,-.22),(.32,-.62,-.46),.05,.05)*U,.05)      # тяжёлые брови, складка лба, складка у носа
    d=su(d,fist(p,WR,(1.94,-.46,2.05),1.08,.16,thick=1.25),.10); f=foot(p,(.72,.10,.40),(.08,-.62),1.75); 
    for i,x in enumerate((-.20,-.03,.13,.27)): f=su(f,ell(p,(.80+x,-.72+.07*abs(i-1),.13),(.105-.008*i,.16,.12)),.03)
    return np.maximum(su(d,f,.1),-p0[...,2])
def cbody(V): p=sym(V); c=mix(np.broadcast_to(C(92,150,198),V.shape).copy(),C(150,200,226),st(.1,.9,S.n0[:,2])*.5); return mix(c,C(60,98,168),st(3.0,1.0,V[:,2])*.4)
TT=[(.24,4.02,.60,3.60),(.60,3.60,.34,3.24),(1.25,4.95,1.52,4.25),(1.52,4.25,1.36,3.75),(1.52,4.25,1.74,3.95),(.50,4.20,.86,4.36),(.86,4.36,1.02,4.08)]
def pbody(V,c,r,m,e):
    p=sym(V); q=hq(p); h=st(-1.2,-1.0,q[:,2]); a,b=makeup(c,r,q,lip=(84,124,176),kl=.35,lash=(40,66,120),shadow=(52,84,150),brow=(236,248,255),blush=(110,120,196),kb=.5,male=1.,browt=2.6,**FK); c=mix(c,a,h); r=r+(b-r)*h
    k=st(.055,.025,stroke(p[:,0]+.03*np.sin(V[:,2]*20),V[:,2],TT))*(V[:,1]<.05)*(V[:,2]>3.1); c=mix(c,C(36,58,140),k*.85); f=st(.62,.80,noise(V*1.4,9)*.6+noise(V*7,4)*.4)*st(-.1,.6,S.n0[:,2]+.4); c=mix(c,C(226,244,255),f*.8); return c,r-.15*f,m,e
FQ=quills(FR,k=.95,T=.05,o='lock',m=7,tilt=.12)
for s_ in FQ: s_['seg']=3
def mantle(p0): p=sym(p0); t=bod(p,'t'); z=p[...,2]; return np.minimum(np.maximum(t-.10,np.maximum(z-5.02,4.45-z)),np.maximum(bod(p,'tl')-.12,np.abs(z-2.72)-.36))
def cfur(V): t=nearest(V,FQ)[1]; return mix(mix(np.broadcast_to(C(128,110,122),V.shape).copy(),C(206,196,206),st(.05,.5,t)),C(248,250,255),st(.55,1,t))
ca=grade(W1.carm,1.3,1.0,1.05)
def pclub(V,c,r,m,e): z=(V-CB)[:,2]; w=(np.abs(z)<.34)*st(.3,.6,np.sin(z*52+np.arctan2(V[:,1]-CB[1],V[:,0]-CB[0]))); k=(np.abs(z)<.34)*1.; b=(np.abs(np.abs(z-1.15)-.15)<.075)|(z<-.82); return mix(mix(c,C(150,104,70)*(.6+.5*w)[:,None],k*.9),C(120,130,150),b*.8),r-.2*b,m+.7*b,e
PARTS=[part('Body',fbody,(-2.55,-1.55,-.02),(2.55,1.25,6.4),.0125,5200,cbody,(None,skin(.004,.007,.5,(90,60,150),.35,30)),post=pbody),
 part('Fur',mantle,(-2.5,-1.5,.5),(2.5,1.6,5.3),.015,900,cfur,(None,fur(r=.12,amp=.06)),(lambda V:st(.02,.0,nearest(V,FQ)[0]),strips(FQ,f=15,amp=.02,ro=.9,root=.62,var=.32)),strips=FQ),
 part('Armor',W1.armor,(-2.5,-1.2,1.9),(2.5,1.0,3.6),.011,1300,ca,(None,leather(14,.012,.6,.03)),(lambda V:st(-.84,-.88,V[:,1])*(np.abs(V[:,0])<.32),bone(amp=.012,ks=.8))),
 part('Ice',W1.ice,(-2.2,-1.5,3.5),(2.2,1.3,7.0),.012,1000,(112,192,240),(None,ice(2.6,.03,.1,.16)),flat=True),
 part('Club',W1.club,(-2.2,-.8,.8),(-1.7,-.2,4.2),.0095,420,(112,82,70),(None,wood(const(0,0,1),.022,9,.85)),post=pclub),
 part('ClubIce',W1.clubice,(-3.0,-1.5,3.2),(-.9,.6,6.2),.014,460,(104,186,240),(None,ice(1.9,.045,.08,.2)),flat=True),
 EYES(H_,U,iris=(170,246,255),ring=(40,110,190),glow=1.,r=.095,white=(216,232,244))]
CUTS={'Body':150,'Fur':60,'Armor':80}
def DENSE(n,p): return 1+.8*st(4.95,5.2,p[:,2])*st(-.2,-.5,p[:,1]) if n=='Body' else np.full(len(p),{'Eyes':2.2,'Fur':.55,'Ice':.7,'ClubIce':.75}.get(n,.85))
NAME='giant'; GLOW=('Eyes',)
