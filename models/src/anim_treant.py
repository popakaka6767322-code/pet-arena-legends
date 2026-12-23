# Скелет и движения древня: тяжёлый лесной великан, крона и борода качаются вслед за шагом
from rigkit import *
from treant import fingers, SH,EL,WR,HA,NC
B={'Hips':(None,(0,.12,2.4),(0,.1,3.0)),'Spine':('Hips',(0,.1,3.0),(0,.06,3.8)),'Chest':('Spine',(0,.06,3.8),(0,0,4.6)),'Head':('Chest',(0,0,4.55),(0,-.05,6.1)),'Crown':('Head',(0,0,6.2),(0,.2,7.9)),'Beard':('Head',(0,-1.15,4.3),(0,-1.35,3.2))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.5,.05,4.6),(1.25,.05,4.8)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(2.3,-.75,.7)),('Leg','Hips',(.72,.12,2.4),(.98,-.1,1.4)),('Shin','Leg',(.98,-.1,1.4),(1.02,.1,.5)),('Foot','Shin',(1.02,.1,.5),(1.08,-.95,.12))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
BONES,SMOOTH,FPS=B,5,30
RAD=dict(Hips=1.,Spine=1.,Chest=1.1,Head=1.15,Crown=.5,Clav=.65,Arm=.6,Fore=.55,Hand=.42,Leg=.72,Shin=.55,Foot=.4)
class Tr(Bip):
    attack=Bip.swipe
    def extra(s,kind,t,h):
        g=lambda n: A(*(*np.atleast_1d(h.get(n,0)),0,0)[:3]); r={'idle':1,'walk':1}.get(kind,2)
        w=S_(t,1 if kind in('idle','walk','run') else 2,-.2)*(1 if kind in('idle','walk','run') else sin(np.pi*t)); v=S_(t,2,-.3)*(kind in('walk','run'))
        return dict(Crown=(-.35*g('Head')[0]*(kind!='faint')+(kind=='faint')*40*st(.4,.6,t)+3*v,0,4*w*r-.3*g('Head')[2]),Beard=(-.6*(g('Hips')+g('Spine')+g('Chest')+g('Head'))[0]*(kind!='faint')+6*v,4*w,3*w*r))
Q=Tr(B,[(-1.2,-.5),(.95,-.5)],RAD,pose=dict(Hips=2,Spine=3,Chest=3,Head=-5),al=(4,6,14,6,0),T=1.6,S=1.5,D=.64,lift=.32,RT=.85,RS=2.4,RD=.42,rlift=.5,drop=.12,swing=20,rswing=36,lean=12,heavy=1,lie=1.4,hop=.8,fist=.5,tip=.75,at=(1.3,1.3,1.4,1.8))
solve=Q.base
def weights(V,names,H,T):    # пальцы висят у самых корней: руку и ногу делим по месту, а не по близости
    W=Q.weights(V,names,H,T); p=sym(V); z=V[:,2]; arm=(z<3.9)&(np.minimum(fingers(p),chain(p,[(*EL,.44),(*WR,.5),(*HA,.34)],.1))<np.minimum(chain(p,[(.72,.12,2.4,.72),(.98,-.1,1.4,.5),(1.02,.1,.5,.5)],.1),np.minimum(cone(p,(1.3,-.1,.3),(1.85,-.55,.0),.3,.07),cone(p,(1.05,.3,3.),(.9,.1,2.2),.6,.6)))); a=np.array([n[:-1] in('Arm','Fore','Hand') for n in names]); W=W*np.where(arm[:,None],a,~a|(z[:,None]>3.4)); k=(st(.5,.3,z)*~arm)[:,None]; W=W/W.sum(1,keepdims=True)*(1-k)+np.where((V[:,0]>0)[:,None],one(names,'FootL'),one(names,'FootR'))*k; return W/W.sum(1,keepdims=True)
def fix(V,W,names):    # крона, верхушка и лицо держатся вместе
    k=st(6.0,6.5,V[:,2]); W=W*(1-k)[:,None]; W[:,names.index('Crown')]+=k; W[:,names.index('Beard')]=0; return W/W.sum(1,keepdims=True)
def bind(o,v,near,inv,names):
    if o=='Eyes': return np.tile(one(names,'Head'),(len(v),1))
    if o=='Vines': return near(v)
    if o in('Nest','Eggs'): return np.tile(one(names,'ClavL'),(len(v),1))
    if o=='Beard': k=st(4.3,3.7,v[:,2])[:,None]; return one(names,'Head')*(1-k)+one(names,'Beard')*k
    if o=='Shrooms': return islands(v,inv,lambda q,i: near(q.mean(0)[None])[0])
    def f(q,i):
        c=q.mean(0); s='L' if c[0]>0 else 'R'; return one(names,'Crown' if c[2]>6 else 'Clav'+s if c[1]<.5 else 'Arm'+s)
    return islands(v,inv,f)
ANIMS=Q.anims(3.4); SPEED=Q.SPEED; CAM=(4.2,33)
