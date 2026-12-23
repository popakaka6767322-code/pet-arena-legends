# Скелет и движения древнего вепря: тяжёлая поступь, бег тараном, удар бивнями снизу вверх
from rigkit import *
from boar import mouth,EAR
B={'Hips':(None,(0,1.8,2.45),(0,.8,2.55)),'Spine':('Hips',(0,.8,2.55),(0,-.4,2.75)),'Chest':('Spine',(0,-.4,2.75),(0,-1.4,2.95)),'Neck':('Chest',(0,-1.4,2.95),(0,-2.1,2.8)),'Head':('Neck',(0,-2.1,2.8),(0,-4.2,2.35)),'Jaw':('Head',(0,-2.7,2.2),(0,-3.85,1.85)),
 'Tail1':('Hips',(0,2.4,2.75),(0,2.9,2.55)),'Tail2':('Tail1',(0,2.9,2.55),(0,3.2,1.2)),'EarL':('Head',(.5,-2.2,3.32),(1.02,-1.62,3.92)),'EarR':('Head',(-.5,-2.2,3.32),(-1.02,-1.62,3.92))}
class Bo(Quad):
    def extra(s,kind,t): return {}
Q=Bo(B,[(.72,-.85,2.4),(.86,-.45,1.6),(.86,-.72,.9),(.85,-.84,.42),(.85,-1.35,.12)],[(.58,1.6,2.3),(.82,1.2,1.5),(.8,2.0,.98),(.81,1.86,.42),(.81,1.35,.12)],{'F':[(-.6,-.42),(.18,-.42)],'B':[(-.6,-.42),(.18,-.42)]},
 dict(Hips=.85,Spine=.95,Chest=1.15,Neck=.85,Head=.6,Tail1=.2,Tail2=.2,FUp=.62,FLow=.4,FFoot=.29,FPaw=.28,BUp=.62,BLow=.4,BFoot=.26,BPaw=.28),(2.9,2.1),(.35,-.05),(.5,.85),1.2,
 T=1.3,S=1.5,D=.66,lf=.34,lb=.28,drop=.08,toe=16,fold=.85,neck=.55,RT=.58,RS=2.1,RD=.27,rf=.7,rb=.6,flex=.6,hop=.15,rdrop=.16,rear=.72,duck=.45,fall=dict(drop=.62,neck=20,head=4,ff=-58,bf=-50,fy=-.7,by=-.35,tail=-6,roll=7))
BONES,weights,SMOOTH=Q.BONES,Q.weights,7
def fix(V,W,names):   # пасть и уши: граница точная
    p=sym(V); m=st(-2.75,-3.0,p[:,1])*(p[:,2]<2.16-.23*np.clip((-2.75-p[:,1])/1.75,0,1)+.02)*(p[:,2]>1.55)*(p[:,0]<.5); W=W*(1-m)[:,None]; W[:,names.index('Jaw')]+=m
    for s,x in (('L',1),('R',-1)): m=ear(V,p,x,EAR); W=W*(1-m)[:,None]; W[:,names.index('Ear'+s)]+=m
    return W
def bind(o,v,near,inv,names):
    if o in ('Eyes','Tusks','Runes'): return np.tile(one(names,'Head'),(len(v),1))
    free=np.array([n[-1] not in 'LR' and n not in ('Jaw','Head') for n in names])
    if o=='Moss': w=near(v)*free; return w/w.sum(1,keepdims=True)
    def f(q,i):
        if o=='Hooves': return one(names,Q.paw(q.mean(0)))
        c=q[np.argsort(q[:,2])[:max(3,len(q)//5)]].mean(0) if o=='Spears' else q.mean(0); w=near(c[None])[0]*free; return w/w.sum()
    return islands(v,inv,f)
def gore(t):   # опустил бивни, рванул вперёд и поддел снизу вверх
    k=lambda *v: key(t,(0,.3,.46,.56,.68,1),v); lift=.5*max(0,sin(np.pi*np.clip((t-.28)/.17,0,1)))+.25*max(0,sin(np.pi*np.clip((t-.7)/.28,0,1)))
    y=k(0,.6,-1.0,-1.15,-1.05,0); ff=k(0,.05,-.95,-1.05,-1.0,0); b=(k(0,0,-.2,-.35,-.3,0),.2*max(0,sin(np.pi*np.clip((t-.36)/.14,0,1))),k(0,0,20,16,10,0),k(0,0,14,12,8,0))
    return Q.solve(dict(Hips=k(0,3,2,-5,-4,0),Spine=k(0,4,0,-5,-3,0),Chest=(k(0,3,4,-9,-6,0),k(0,3,3,-4,-2,0),0),Neck=(k(0,7,16,-22,-16,0),0,k(0,6,4,-8,-4,0)),Head=(k(0,4,12,-24,-16,0),k(0,8,8,-14,-8,0),0),Jaw=k(0,4,10,16,8,0),Tail1=k(0,10,-24,-18,-6,0),Tail2=(k(0,8,-26,-14,0,0),0,8*S_(t,2)*(1-t)*t*4),**Q.ears(k(0,-26,-34,-30,-18,0))),
      A(0,y,k(0,-.34,-.28,-.05,-.08,0)),{'FL':(ff,lift,lift*40,lift*30),'FR':(ff*.8,lift*.8,lift*36,lift*26),'BL':b,'BR':b})
ANIMS=Q.anims(gore,1.2); SPEED=Q.SPEED; CAM=(2.5,24)
