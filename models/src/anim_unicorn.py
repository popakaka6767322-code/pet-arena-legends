# Скелет и движения лунного единорога: поступь и прыжки общие с небесным оленем, хвост струится следом, бьёт рогом
from rigkit import *
from anim_stag import De,charge
from unicorn import F_,B_,HC,TP
B={'Hips':(None,(0,1.7,3.8),(0,.75,3.75)),'Spine':('Hips',(0,.75,3.75),(0,-.35,3.75)),'Chest':('Spine',(0,-.35,3.75),(0,-1.0,4.0)),'Neck':('Chest',(0,-1.0,4.0),(0,-1.45,4.9)),'Neck2':('Neck',(0,-1.45,4.9),(0,-1.95,5.8)),'Head':('Neck2',(0,-1.98,5.85),(0,-3.4,5.4))}
P=[tuple(TP[0]),tuple(TP[4]),tuple(TP[8]),tuple(TP[13]+A(0,.3,-.6))]
for i in range(3): B[f'Tail{i+1}']=('Hips' if i==0 else f'Tail{i}',P[i],P[i+1])
for q,x in (('L',1),('R',-1)): B['Ear'+q]=('Head',((HC[0]+.2)*x,HC[1]+.12,HC[2]+.3),((HC[0]+.34)*x,HC[1]+.18,HC[2]+.92))
class Un(De):
    def solve(s,l,mv,feet):
        t,b=s.t; l.setdefault('Tail2',(6*S_(t,b,-.18),0,9*S_(t,1,-.1))); l.setdefault('Tail3',(9*S_(t,b,-.36),0,12*S_(t,1,-.25))); return De.solve(s,l,mv,feet)
def timed(f,b): return lambda s,t: (setattr(s,'t',(t,b)),f(s,t))[1]
for n_,b_ in (('idle',2),('walk',2),('run',1),('hit',1),('faint',1),('cast',2),('buff',2),('ult',2)): setattr(Un,n_,timed(getattr(De,n_),b_))
Q=Un(B,F_,B_,{'F':[(-.48,-.72),(.16,-.72)],'B':[(-.48,-.72),(.16,-.72)]},
 dict(Hips=.8,Spine=.75,Chest=.85,Neck=.65,Neck2=.45,Head=.5,Tail1=.2,Tail2=.2,Tail3=.2,FUp=.45,FLow=.3,FFoot=.2,FPaw=.24,BUp=.56,BLow=.36,BFoot=.2,BPaw=.24),(4.15,3.35),(.15,-.18),(.45,.75),2.1,
 S=1.8,lf=.95,lb=.6,T=1.1,D=.56,RT=.78,RS=2.7,RD=.2,toe=28,drop=.08,rf=1.1,rb=.9,rdrop=.16,hop=.26,flex=.6,neck=.7,mf=-.1,mb=-.05,fold=.9,tailz=.35,fall=dict(drop=2.25,paw=78,dz=-.7,neck=44,head=14,ff=-70,bf=-62,fy=-.55,by=-.75,tail=10,roll=3))
BONES,weights,SMOOTH=Q.BONES,Q.weights,6
def fix(V,W,names):
    p=sym(V); h=((V[:,1]<-2.05)&(V[:,2]>5.0)|(V[:,2]>6.15))[:,None]*st(-1.75,-2.15,V[:,1])[:,None]; W=W*(1-h)+one(names,'Head')*h; e=(st(6.4,6.55,V[:,2])*(p[:,0]>.12)*(V[:,1]>-2.3))[:,None]; return W*(1-e)+np.where(V[:,:1]>0,one(names,'EarL'),one(names,'EarR'))*e
def bind(o,v,near,inv,names):
    n=len(v); O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1))
    if o in('Eyes','Horn'): return T_('Head')
    leg=lambda c,part: O(('F' if c[1]<.5 else 'B')+part+('L' if c[0]>0 else 'R'))
    if o=='Silver': return islands(v,inv,lambda q,i: leg(q.mean(0),'Paw') if q[:,2].mean()<1 else O('Chest')*.6+O('Neck')*.4)
    if o=='Feathers': return islands(v,inv,lambda q,i: leg(q.mean(0),'Paw')*.5+leg(q.mean(0),'Foot')*.5)
    if o=='TailHair': e=np.interp(np.stack([np.linalg.norm(v-c,axis=1) for c in TP]).argmin(0),[0,4,8,13],[0,1,2,3]); W=np.stack([np.clip(1.15-abs(e-i-.45),0,1)**2+1e-9 for i in range(3)],1); W/=W.sum(1,keepdims=True); return sum(W[:,i:i+1]*O(f'Tail{i+1}') for i in range(3))
    return near(v)
def horn(t): Q.t=(t,2); return charge(t,Q)
ANIMS=Q.anims(horn,1.2); SPEED=Q.SPEED; CAM=(4.1,31)
