# Скелет и движения теневой пантеры
from rigkit import *
from panther import PV,HS,SM,hd
up=lambda *q: tuple((A(*q)-PV)*HS+PV)
EAR=((.36,-2.05,3.72),(.66,-1.88,4.22),.24,.13,(.35,-1,.1),.07)
B={'Hips':(None,(0,1.8,2.6),(0,.8,2.55)),'Spine':('Hips',(0,.8,2.55),(0,-.4,2.6)),'Chest':('Spine',(0,-.4,2.6),(0,-1.2,2.85)),'Neck':('Chest',(0,-1.2,2.85),(0,-2.0,3.35)),'Head':('Neck',(0,-2.0,3.35),up(0,-2.95,3.45)),'Jaw':('Head',up(0,-2.25,3.15),up(0,-2.8,2.98)),
 'Tail1':('Hips',(0,2.35,2.7),(0,2.95,2.35)),'Tail2':('Tail1',(0,2.95,2.35),(0,3.5,2.3)),'Tail3':('Tail2',(0,3.5,2.3),(0,4.0,2.65)),'Tail4':('Tail3',(0,4.0,2.65),(0,4.8,3.6)),'Tail5':('Tail4',(0,4.8,3.6),(0,5.7,4.6)),'EarL':('Head',up(.37,-2.03,3.78),up(.66,-1.88,4.22)),'EarR':('Head',up(-.37,-2.03,3.78),up(-.66,-1.88,4.22))}
class Pa(Quad):
    def walk(s,t):   # крадётся: брюхом к земле, лопатки ходят, голова не качается
        feet={k+q:s.step(t+p,k) for k,q,p in (('B','L',0),('F','L',.78),('B','R',.5),('F','R',.28))}; r=S_(t,1,.05)
        return s.solve(dict(Hips=(-3,4*S_(t,1,-.1),5*S_(t,1,.25)),Spine=(2,0,-6*S_(t,1,.25)),Chest=(5,-7*r,-4*S_(t,1,.2)),Neck=(24,4*r,3*S_(t,1,.2)),Head=(-26,3*r,2*S_(t,1,.2)),Jaw=2,Tail1=(-12,0,8*S_(t,1,.05)),Tail2=(-4,0,12*S_(t,1,-.08)),Tail3=(4,0,15*S_(t,1,-.2)),Tail4=(5,0,16*S_(t,1,-.33)),Tail5=(6*S_(t,1),0,18*S_(t,1,-.46)),**s.ears(-22)),A(.06*r,0,-.55+.03*S_(t,2)),feet)
    def run(s,t):   # как гепард: сжалась в комок, распрямилась в струну
        c=lambda p: cos(2*np.pi*(t-p)); fx=c(.92); H=((.24,.38,.6,.86,1),(.95,1.55,.4,-1.35,-1.35),(0,.42,.85,.45,0),(28,60,40,0,0),(26,62,38,0,0)); F=((.24,.4,.62,.86,1),(1.0,.9,-.2,-1.5,-1.3),(0,.55,.95,.7,0),(30,90,60,0,0),(28,80,50,-8,0))
        h=lambda p: s.stride(t-p,.24,-1.35,.95,H); f=lambda p: s.stride(t-p,.24,-1.3,1.0,F)
        return s.solve(dict(Hips=-19*fx-5*c(.15),Spine=26*fx,Chest=11*fx,Neck=17-15*fx+5*c(.15),Head=-16-2*fx,Jaw=8+6*c(.4),Tail1=6+13*c(.25),Tail2=2+12*c(.37),Tail3=12*c(.5),Tail4=(4+13*c(.62),0,7*S_(t)),Tail5=(6+15*c(.75),0,8*S_(t,1,-.12)),**s.ears(-30)),A(0,.22*c(.5),-.18+.2*cos(4*np.pi*(t-.41))),{'BL':h(0),'BR':h(.06),'FL':f(.5),'FR':f(.59)})
Q=Pa(B,[(.55,-.85,2.5),(.68,-.42,1.65),(.68,-.75,.88),(.69,-.92,.3),(.69,-1.55,.12)],[(.48,1.65,2.45),(.68,1.18,1.65),(.67,2.15,1.0),(.68,1.95,.3),(.69,1.3,.12)],{'F':[(-.8,-.3),(.22,-.3)],'B':[(-.8,-.3),(.22,-.3)]},
 dict(Hips=.7,Spine=.62,Chest=.78,Neck=.55,Head=.6,Tail1=.24,Tail2=.2,Tail3=.18,FUp=.47,FLow=.31,FFoot=.24,FPaw=.25,BUp=.52,BLow=.32,BFoot=.21,BPaw=.24),(3.0,2.2),(.3,-.08),(.45,.82),1.2,
 drop=.16,rdrop=.2,flex=1.25,T=1.6,S=1.6,D=.68,lf=.34,lb=.26,RT=.6,RS=2.3,RD=.24,neck=.8,fall=dict(drop=1.25,neck=30,head=6,ff=-62,bf=-52,fy=-.75,by=-.35,tail=-6))
BONES,weights,SMOOTH=Q.BONES,Q.weights,6
def fix(V,W,names):
    p=hd(sym(V)); m=st(-2.28,-2.5,p[:,1])*(p[:,2]<np.interp(p[:,1],[-3.1,-2.95,-2.75,-2.42],[3.0,3.1,3.18,3.21]))*(p[:,2]>2.6)*(V[:,2]>2.4); W=W*(1-m)[:,None]; W[:,names.index('Jaw')]+=m
    for s,x in (('L',1),('R',-1)): m=ear(V,p,x,EAR); W=W*(1-m)[:,None]; W[:,names.index('Ear'+s)]+=m
    return W
def bind(o,v,near,inv,names):
    if o=='Eyes': return np.tile(one(names,'Head'),(len(v),1))
    if o=='Smoke':   # струйки: хвостовые гнутся с хвостом, спинные держатся за своё основание, нижние за лапы
        i=np.stack([chain(v,w,.05) for w in SM]).argmin(0); root=np.array([w[0][:3] for w in SM])[i]; free=np.array([n[-1] not in 'LR' for n in names]); w=np.zeros((len(v),len(names))); tl=[names.index('Tail%d'%k) for k in (2,3,4,5)]
        d=np.stack([cone(v,BONES['Tail%d'%k][1],BONES['Tail%d'%k][2],1e-3,1e-3) for k in (2,3,4,5)],1); g=1/np.maximum(d,.15)**3; w[:,tl]=g/g.sum(1,keepdims=True)
        m=(i>=6)&(i<15); b=near(root[m])*free; w[m]=b/b.sum(1,keepdims=True); m=i>=15; w[m]=[one(names,('F' if r[1]<.6 else 'B')+'Paw'+('L' if r[0]>0 else 'R')) for r in root[m]]; return w
    def f(q,i):
        c=q.mean(0); p=hd(sym(c[None]))[0]; return one(names,Q.paw(c) if c[2]<2 else 'Jaw' if np.linalg.norm(p-A(.135,-2.74,3.1))<.07 else 'Head')
    return islands(v,inv,f)
def pounce(t):   # прижалась, прыгнула, ударила лапой и укусила
    k=lambda *v: key(t,(0,.3,.44,.54,.66,1),v); a=max(0,sin(np.pi*np.clip((t-.3)/.24,0,1))); w=np.clip((t-.36)/.2,0,1); sw=sin(np.pi*w); back=.25*max(0,sin(np.pi*np.clip((t-.68)/.3,0,1)))
    y=k(0,.6,-.9,-1.35,-1.3,0); fy=k(0,.1,-1.0,-1.35,-1.3,0)
    return Q.solve(dict(Hips=k(0,6,-10,2,0,0),Spine=k(0,4,-6,2,0,0),Chest=(k(0,4,-8,6,3,0),0,k(0,0,-8,8,4,0)),Neck=k(0,-14,4,16,12,0),Head=k(0,-2,-14,-8,-6,0),Jaw=k(0,12,38,-2,0,0),Tail1=k(0,10,-18,-6,-2,0),Tail2=(k(0,6,-10,0,0,0),0,10*S_(t,2)*(1-t)*t*4),Tail3=k(0,6,-8,8,2,0),Tail4=(k(0,-10,14,12,0,0),0,14*S_(t,2,-.1)*(1-t)),Tail5=(k(0,-12,20,16,0,0),0,14*S_(t,2,-.2)*(1-t)),**Q.ears(k(0,-30,-34,-30,-22,0))),
      A(0,y,k(0,-.5,.25,-.25,-.25,0)),{'FL':(fy-.5*sw,.35*a+back,30*a+20*back,20*a),'FR':(fy*.9-.75*sw,.4*a+1.15*sw+back,30*a-25*sw,-30*sw),'BL':(k(0,0,-.1,-.75,-.75,0),.5*max(0,sin(np.pi*np.clip((t-.36)/.16,0,1)))+back,k(0,0,30,12,8,0),k(0,0,18,8,6,0)),'BR':(k(0,0,0,-.55,-.55,0),.45*max(0,sin(np.pi*np.clip((t-.4)/.16,0,1)))+back,k(0,0,30,12,8,0),k(0,0,18,8,6,0))})
ANIMS=Q.anims(pounce); SPEED=Q.SPEED
