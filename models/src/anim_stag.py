# Скелет и движения небесного оленя
from rigkit import *
from stag import PV,HS,hd
up=lambda *q: tuple((A(*q)-PV)*HS+PV)
EAR=((.28,-1.75,5.72),(1.12,-1.55,5.92),.2,.09,(.1,-1,.25))
B={'Hips':(None,(0,1.6,3.75),(0,.7,3.7)),'Spine':('Hips',(0,.7,3.7),(0,-.35,3.7)),'Chest':('Spine',(0,-.35,3.7),(0,-1.0,3.95)),'Neck':('Chest',(0,-1.0,3.95),(0,-1.35,4.6)),'Neck2':('Neck',(0,-1.35,4.6),(0,-1.65,5.25)),'Head':('Neck2',(0,-1.65,5.3),up(0,-3.0,5.25)),
 'Tail1':('Hips',(0,2.05,3.9),(0,2.6,3.2)),'EarL':('Head',up(.3,-1.75,5.72),up(1.12,-1.55,5.92)),'EarR':('Head',up(-.3,-1.75,5.72),up(-1.12,-1.55,5.92))}
Q=Quad(B,[(.45,-.75,3.45),(.52,-.42,2.5),(.52,-.62,1.5),(.52,-.58,.72),(.52,-.84,.1)],[(.44,1.5,3.55),(.56,1.08,2.6),(.54,1.8,1.65),(.54,1.62,.72),(.54,1.38,.1)],{'F':[(-.42,-.76),(.1,-.76)],'B':[(-.42,-.76),(.1,-.76)]},
 dict(Hips=.7,Spine=.65,Chest=.75,Neck=.5,Neck2=.42,Head=.5,Tail1=.2,FUp=.42,FLow=.26,FFoot=.17,FPaw=.2,BUp=.5,BLow=.32,BFoot=.18,BPaw=.2),(4.1,3.3),(.15,-.18),(.45,.75),2.1,
 S=1.7,lf=.5,lb=.42,T=1.,toe=30,drop=.08,rf=1.15,rb=.95,rdrop=.16,hop=.26,flex=.65,neck=.7,earz=True,mf=-.1,mb=-.05,fold=.9,fall=dict(drop=2.3,paw=78,dz=-.7,neck=46,head=16,ff=-70,bf=-62,fy=-.55,by=-.75,tail=10,roll=3))
BONES,weights,SMOOTH=Q.BONES,Q.weights,6
def fix(V,W,names):
    p=hd(sym(V))
    for s,x in (('L',1),('R',-1)): m=ear(V,p,x,EAR); W=W*(1-m)[:,None]; W[:,names.index('Ear'+s)]+=m
    return W
def bind(o,v,near,inv,names):
    if o!='Gold': return np.tile(one(names,'Head'),(len(v),1))
    def f(q,i):
        c=q.mean(0)
        if c[2]>3: return near(q).mean(0)     # ожерелье
        return one(names,('F' if c[1]<.5 else 'B')+('Paw' if c[2]<.7 else 'Foot')+('L' if c[0]>0 else 'R'))
    return islands(v,inv,f)
def charge(t):   # роет копытом, опускает рога, бьёт снизу вверх
    k=lambda *v: key(t,(0,.3,.46,.56,.7,1),v); dig=max(0,sin(np.pi*np.clip((t-.05)/.24,0,1))); a=max(0,sin(np.pi*np.clip((t-.3)/.18,0,1))); back=.3*max(0,sin(np.pi*np.clip((t-.72)/.26,0,1))); ff=k(0,0,-1.0,-1.15,-1.05,0)
    b=(k(0,0,0,-.15,-.15,0),back*.8,k(0,0,24,20,14,0),k(0,0,26,22,14,0))
    return Q.solve(dict(Hips=k(0,3,2,-7,-4,0),Spine=k(0,3,2,-5,-3,0),Chest=k(0,6,8,-6,-4,0),Neck=k(0,40,62,6,2,0),Head=k(0,26,30,-14,-8,0),Tail1=k(0,-20,-34,-20,-10,0),**Q.ears(k(0,-24,-30,-20,-10,0))),A(0,k(0,.35,-1.0,-1.3,-1.15,0),k(0,-.3,-.3,.0,-.05,0)),
      {'FL':(ff,.5*a+back,30*a,30*a),'FR':(ff*.8+.35*dig*S_(t*8)-.15*dig,.45*dig+.4*a+back,50*dig+30*a,40*dig),'BL':b,'BR':b})
ANIMS=Q.anims(charge,1.2); SPEED=Q.SPEED; CAM=(3.6,27)
