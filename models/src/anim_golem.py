# Скелет и движения каменного голема: каждая глыба твёрдая и держится за одну кость, гнётся только светящаяся сердцевина
from rigkit import *
from golem import RK,HD
B={'Hips':(None,(0,1.6,2.7),(0,.75,2.8)),'Spine':('Hips',(0,.75,2.8),(0,.1,2.95)),'Chest':('Spine',(0,.1,2.95),(0,-1.1,3.2)),'Neck':('Chest',(0,-1.1,3.2),(0,-1.75,3.25)),'Head':('Neck',(0,-1.75,3.25),(0,-3.37,3.45)),'Jaw':('Head',(0,-2.28,3.02),(0,-3.44,2.84)),
 'Tail1':('Hips',(0,2.1,2.6),(0,2.65,2.45)),'Tail2':('Tail1',(0,2.65,2.45),(0,3.3,2.2))}
class Go(Quad):
    def idle(s,t): b=S_(t); return s.solve(dict(Hips=.6*b,Spine=-1.2*b,Chest=(-1.6*b,1.2*S_(t,1,.25),0),Neck=(1.5*S_(t,1,-.15),0,2*S_(t,1,.3)),Head=(1.5*S_(t,1,-.25),0,3*S_(t,1,.3)),Jaw=2+2*b,Tail1=(0,0,6*b),Tail2=(0,0,8*S_(t,1,-.12))),A(.04*S_(t,1,.2),0,-.12+.05*b),{})
Q=Go(B,[(1.3,-.65,3.3),(1.5,-.4,1.95),(1.58,-1.0,.85),(1.6,-1.05,.5),(1.62,-1.95,.2)],[(.9,1.55,2.5),(1.04,1.32,1.3),(1.08,1.72,.75),(1.08,1.66,.45),(1.08,1.0,.2)],{'F':[(-1.05,-.48),(.5,-.48)],'B':[(-.75,-.45),(.45,-.45)]},
 dict(Hips=.8,Spine=.9,Chest=1.,Neck=.55,Head=.45,Tail1=.3,Tail2=.2,FUp=.5,FLow=.45,FFoot=.4,FPaw=.4,BUp=.45,BLow=.4,BFoot=.36,BPaw=.36),(3.9,3.0),(.6,.2),(.4,.8),1.3,
 T=1.4,S=1.15,D=.66,lf=.4,lb=.28,drop=.16,fold=.35,toe=9,RT=.56,RS=1.35,RD=.3,rf=.6,rb=.45,rdrop=.24,hop=.24,flex=.6,neck=.5,mf=-.05,mb=0,fall=dict(drop=1.25,neck=12,head=6,ff=0,bf=0,fy=-.55,by=-.2,tail=-12,roll=5,pitch=6))
BONES,SMOOTH=Q.BONES,0
MAP={1:'Chest',2:'Chest',3:'Hips',4:'Chest',5:'FUp',6:'FLow',7:'FPaw',8:'BUp',9:'BPaw',10:'Spine',11:'Tail1',12:'Tail2',13:'Chest',14:'FPaw',15:'FPaw',16:'FPaw',17:'BPaw',18:'BPaw',19:'FLow',20:'Chest',31:'Head',32:'Head',33:'Jaw',34:'Head',35:'Head',36:'Head'}
def owner(V):
    L=RK+HD; i=np.stack([rock(sym(V),c,r,s) for c,r,s in L]).argmin(0); return [MAP[L[j][2]]+(('L' if x>0 else 'R') if MAP[L[j][2]][1:] in ('Up','Low','Paw') else '') for j,x in zip(i,V[:,0])]
def weights(V,names,H,T): return np.stack([one(names,n) for n in owner(V)])
def fix(V,W,names): return W
def bind(o,v,near,inv,names):
    H=np.array([BONES[n][1] for n in names]); T=np.array([BONES[n][2] for n in names])
    if o=='Eyes': return np.tile(one(names,'Head'),(len(v),1))
    if o=='Core': return Q.weights(v,names,H,T)
    if o=='Bone': return islands(v,inv,lambda q,i: one(names,'Head' if q.mean(0)[2]>3.7 else 'Jaw'))
    def f(q,i):    # кристалл держится за глыбу под своим основанием
        w=near(q[np.argsort(q[:,2])[:4]]).mean(0); return one(names,names[int(w.argmax())])
    return islands(v,inv,f)
def slam(t):   # встал на задние, обрушил оба кулака
    k=lambda *v: key(t,(0,.4,.52,.6,.74,1),v); u=k(0,1.9,1.5,0,0,0); y=k(0,-.35,-1.1,-1.0,-.95,0); back=.22*max(0,sin(np.pi*np.clip((t-.76)/.23,0,1))); b=(0,0,k(0,-4,4,8,6,0),k(0,0,2,5,4,0)); q=.05*S_(t*9)*st(.6,.61,t)*st(.74,.64,t)
    return Q.solve(dict(Hips=k(0,-26,-16,8,6,0),Spine=k(0,-7,-3,5,3,0),Chest=k(0,-7,0,7,4,0),Neck=k(0,8,4,-6,-4,0),Head=k(0,10,4,-10,-6,0),Jaw=k(0,22,26,0,2,0),Tail1=k(0,20,8,-14,-8,0),Tail2=k(0,14,4,-12,-6,0)),A(0,k(0,.3,-.25,-.5,-.45,0),k(0,-.16,-.1,-.34,-.3,0)+q),{'FL':(y,u+back,k(0,-20,-10,0,0,0),k(0,-26,-10,0,0,0)),'FR':(y,u+back,k(0,-20,-10,0,0,0),k(0,-26,-10,0,0,0)),'BL':b,'BR':b})
ANIMS=Q.anims(slam,1.4); SPEED=Q.SPEED; CAM=(2.7,24)
