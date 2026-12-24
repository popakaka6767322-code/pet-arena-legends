# Древний вепрь: жёсткая щетина, морда в складках, шрамы, мох и камни на спине, бивни с горящими рунами
from human import *
W1=old('boar'); from boar import FUR,TUSK,TUSK2,mouth; from anim_boar import B as BN
SCALE=1.75
FQ=tufts_(FUR,1.,.05,'lock',3,.12); 
def fbody(p0):
    F=W1.FUR; W1.FUR=[]; p=sym(p0); d=W1.body(p0); W1.FUR=F; d=flesh(d,p,[(.72,-.85,2.4,.68),(.86,-.45,1.6,.45),(.86,-.72,.88,.29)],.12); d=flesh(d,p,[(.58,1.6,2.3,.7),(.82,1.2,1.5,.46),(.8,2.0,.98,.27)],.12)
    for i in range(5): d=su(d,cone(p,(.10,-3.35+.20*i,2.98+.05*i),(.34,-3.22+.18*i,2.86+.06*i),.05,.035),.05)                              # складки на рыле
    for i in range(3): d=su(d,cone(p,(.52+.05*i,-2.86+.18*i,2.72),(.50+.06*i,-2.80+.20*i,2.36),.05,.04),.06)                               # складки на щеке
    d=su(d,cone(p,(.20,-3.18,3.02),(.60,-2.76,3.22),.07,.09),.05); d=ss(d,chain(p,[(.17,-4.30,2.33,.05),(.22,-4.22,2.36,.035),(.30,-4.08,2.36,.012)],.02),.03)
    d=su(d,chain(p,[(.03,-4.27,2.62,.05),(.30,-4.20,2.55,.05),(.40,-4.16,2.28,.045),(.27,-4.18,2.02,.045)],.03),.05)                        # край пятачка
    return np.maximum(d,-p0[...,2]+.12)
cb=grade(W1.cbody,1.35,.95,1.12); fl=boneflow(BN)
def cbody(V): d,t,x,i=nearest(V,FQ); n=RN[i]; q=mix(np.broadcast_to(C(66,42,32),V.shape),C(196,150,100),st(.35,1,t)); q=mix(q,C(40,28,28),(V[:,1]<2)*(np.abs(V[:,0])<.5)*(V[:,2]>3)*.55); return mix(cb(V),q*(.8+.4*n)[:,None],st(.02,.0,d))
RN=np.random.RandomState(4).uniform(size=2000)
bare=lambda V:np.maximum(st(-3.05,-3.45,V[:,1]),st(1.0,.6,V[:,2])*.6)
def moss_(): 
    a=fur(r=.055,amp=.045,flow=const(0,.2,-1),strand=.01,ro=.95,tip=.5,var=.5,dark=.45); return a
def cmoss(V): n=noise(V*3,3); c=mix(np.broadcast_to(C(74,122,38),V.shape).copy(),C(156,184,66),st(.45,.75,n)); return mix(c,C(38,74,34),st(.1,-.5,S.n0[:,2])*.7)
def ctusk(V): t=arc(TUSK)(V); return mix(np.broadcast_to(C(150,108,64),V.shape).copy(),C(246,232,198),st(.05,.65,t))
def cspear(V): return grade(W1.cspear,1.2,1.,1.)(V)
flat=lambda *k:tuple(k)
PARTS=[part('Body',fbody,(-2.3,-4.8,-.1),(2.3,3.8,5.6),.0165,5600,cbody,(None,fur(r=.12,amp=.05,flow=fl,ro=.88,tip=.3,var=.35)),(bare,hide(7,.022,.55,1.6)),(on(FQ),strips(FQ,f=13,amp=.022,root=.7,var=.25)),strips=FQ,seg=3),
 part('Moss',W1.moss,(-1.7,-2,2.2),(1.7,2.5,5.0),.0165,1500,cmoss,(None,moss_())),
 part('Stones',W1.stones,(-1.5,-1.8,2.4),(1.6,2.1,4.6),.0155,620,(146,142,140),(None,stone(2.2,.06,.9,.9,moss=.9,mc=(96,146,46))),flat=True),
 part('Tusks',W1.tusks,(-1.2,-4.9,1.7),(1.2,-2.8,3.7),.0095,1100,ctusk,(None,horn(arc(TUSK),40,.010,.35))),
 part('Hooves',W1.hooves,(-1.4,-1.7,-.05),(1.4,2.2,.65),.0115,620,(62,48,44),(None,horn(lambda V:V[:,2]*1.2,26,.012,.45))),
 part('Spears',W1.spears,(-1.7,-1.6,3.0),(1.3,1.5,6.1),.0105,420,cspear,(None,wood(const(.1,.1,1),.018,9,.85,n=10,step=.06))),
 part('Runes',W1.runes,(-1.2,-4.9,1.7),(1.2,-3.4,3.6),.0095,520,(130,255,140),(None,glowing(1.,.3))),
 part('Eyes',W1.eyes,(-.8,-3.3,2.7),(.8,-2.7,3.2),.006,180,(255,214,70),(None,plain(.08)),post=beye(lambda p:p,(.445,-3.0,2.955),(.17,.09,.065),(0,-25,28),(0,2),(255,196,50),(170,60,10),.9,pup=.36)),
 part('Shrooms',W1.spots,(-1.1,-1.5,3.1),(.8,1.6,4.7),.010,340,(110,240,225),(None,glowing(.85,.4)))]
CUTS={'Body':170,'Moss':70}
def DENSE(n,p): return 1+.8*st(-2.2,-2.7,p[:,1]) if n=='Body' else np.full(len(p),{'Runes':.35,'Shrooms':.4,'Spears':.6,'Hooves':.7,'Eyes':1.8,'Moss':.8,'Stones':.8}.get(n,.9))
NAME='boar'; GLOW=('Runes','Eyes','Shrooms')
