# Скелет и движения пепельного волка
from rigkit import *
from wolf import PV,HS,FL,hd
up=lambda *q: tuple((A(*q)-PV)*HS+PV)
EAR=((.36,-2.05,4.45),(.72,-1.62,5.25),.33,.15,(.35,-1,.1))
B={'Hips':(None,(0,1.75,2.85),(0,.8,2.88)),'Spine':('Hips',(0,.8,2.88),(0,-.35,2.95)),'Chest':('Spine',(0,-.35,2.95),(0,-1.15,3.3)),'Neck':('Chest',(0,-1.15,3.3),(0,-1.95,4.0)),'Head':('Neck',(0,-1.95,4.0),up(0,-3.6,4.1)),'Jaw':('Head',up(0,-2.35,3.83),up(0,-3.4,3.58)),
 'Tail1':('Hips',(0,2.3,2.9),(0,2.85,2.7)),'Tail2':('Tail1',(0,2.85,2.7),(0,3.4,2.7)),'Tail3':('Tail2',(0,3.4,2.7),(0,4.6,3.1)),'EarL':('Head',up(.38,-2.05,4.5),up(.72,-1.62,5.25)),'EarR':('Head',up(-.38,-2.05,4.5),up(-.72,-1.62,5.25))}
Q=Quad(B,[(.62,-.85,2.85),(.76,-.42,1.85),(.76,-.74,.95),(.74,-.9,.3),(.74,-1.6,.12)],[(.52,1.55,2.75),(.74,1.1,1.8),(.72,2.1,1.08),(.73,1.92,.3),(.73,1.2,.12)],{'F':[(-.85,-.3),(.25,-.3)],'B':[(-.85,-.3),(.25,-.3)]},
 dict(Hips=.75,Spine=.72,Chest=.9,Neck=.62,Head=.6,Tail1=.3,Tail2=.32,Tail3=.3,FUp=.5,FLow=.34,FFoot=.27,FPaw=.27,BUp=.55,BLow=.36,BFoot=.25,BPaw=.26),(3.35,2.5),(.35,-.05),(.45,.85),1.35,
 fall=dict(drop=1.33,neck=34,head=4,ff=-62,bf=-52,fy=-.75,by=-.35,tail=-18))
BONES,weights,SMOOTH=Q.BONES,Q.weights,6
def fix(V,W,names):   # пасть и уши: граница точная, сглаживать её нельзя
    p=hd(sym(V)); m=st(-2.35,-2.62,p[:,1])*(p[:,2]<np.interp(p[:,1],[-3.6,-3.2,-2.9,-2.6],[3.77,3.8,3.83,3.86]))*(p[:,2]>3.2)*(V[:,2]>3.0); W=W*(1-m)[:,None]; W[:,names.index('Jaw')]+=m
    for s,x in (('L',1),('R',-1)): m=ear(V,p,x,EAR); W=W*(1-m)[:,None]; W[:,names.index('Ear'+s)]+=m
    return W
def bind(o,v,near,inv,names):
    if o=='Eyes': return np.tile(one(names,'Head'),(len(v),1))
    if o=='Flames':   # язык пламени на спине целиком держится за своё основание, иначе его мнут уши
        D=np.stack([blade(sym(v),*it) for it in FL]); a=np.stack([it[0] for it in FL])[D.argmin(0)]; a[:,0]=np.sign(v[:,0])*np.abs(a[:,0])
        w=near(np.where((v[:,1]>2.4)[:,None],v,a))*np.array([n[-1] not in 'LR' for n in names]); assert w.sum(1).min()>.05; return w/w.sum(1,keepdims=True)
    def f(q,i):
        c=q.mean(0); p=hd(sym(c[None]))[0]
        if o=='Shards': return near(q).mean(0)
        return one(names,Q.paw(c) if c[2]<3 else 'Jaw' if np.linalg.norm(p-A(.135,-3.27,3.76))<.09 or np.linalg.norm(p-A(.225,-3.06,3.76))<.07 else 'Head')
    return islands(v,inv,f)
def bite(t):
    k=lambda *v: key(t,(0,.27,.42,.5,.6,1),v) # покой, замах, бросок, укус, удержание, покой
    lift=.5*max(0,sin(np.pi*np.clip((t-.27)/.15,0,1)))+.25*max(0,sin(np.pi*np.clip((t-.62)/.36,0,1))); sh=S_(t*7)*6*st(.5,.54,t)*st(.74,.62,t); ff=k(0,0,-.95,-1.0,-.95,0); fl=k(0,0,18,0,0,0)
    b=(0,.12*k(0,0,1,1,.9,0),k(0,0,22,24,20,0),k(0,0,16,18,15,0))
    return Q.solve(dict(Hips=k(0,4,-5,-4,-3,0),Spine=k(0,3,-4,-3,-2,0),Chest=k(0,5,-6,0,0,0),Neck=(k(0,-16,14,24,20,0),0,sh),Head=(k(0,-4,-26,-6,-6,0),sh*.8,sh),Jaw=k(0,10,34,-9,-7,0),Tail1=k(0,14,-14,-10,-6,0),Tail2=(k(0,8,-12,-8,-4,0),0,8*S_(t,2)*(1-t)*t*4),Tail3=k(0,8,-14,6,2,0),**Q.ears(k(0,-28,-34,-30,-24,0))),
      A(0,k(0,.55,-1.0,-1.15,-1.0,0),k(0,-.42,-.2,-.25,-.25,0)),{'FL':(ff,lift,fl+lift*50,lift*40),'FR':(ff*.8,lift*.8,fl+lift*45,lift*36),'BL':b,'BR':b})
ANIMS=Q.anims(bite); SPEED=Q.SPEED
