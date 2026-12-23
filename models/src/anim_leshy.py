# Скелет и движения Лешего: сутулая тяжёлая поступь, обереги качаются на рогах, плащ волочится следом
from rigkit import *
from leshy import SH,EL,WR,HA,HG
B={'Hips':(None,(0,.15,2.8),(0,.2,3.3)),'Spine':('Hips',(0,.2,3.3),(0,.4,4.0)),'Chest':('Spine',(0,.4,4.0),(0,.1,5.0)),'Neck':('Chest',(0,0,5.05),(0,-.45,5.45)),'Head':('Neck',(0,-.5,5.5),(0,-1.9,5.2)),'Jaw':('Head',(0,-.72,5.4),(0,-2.0,4.6)),'Cape1':('Chest',(0,.65,4.9),(0,1.0,3.4)),'Cape2':('Cape1',(0,1.0,3.4),(0,1.3,1.6))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.3,.1,4.9),(1.2,.1,4.95)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(2.1,-.85,1.0)),('Leg','Hips',(.5,.15,2.8),(.78,-.32,1.75)),('Shin','Leg',(.78,-.32,1.75),(.74,.28,.7)),('Foot','Shin',(.74,.28,.7),(.8,-.6,.1))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
for i,(c,L) in enumerate(HG): B[f'Charm{i}']=('Head',tuple(c),tuple(A(*c)-A(0,0,L)))
BONES,SMOOTH,FPS=B,4,30
RAD=dict(Hips=.55,Spine=.32,Chest=.6,Neck=.4,Clav=.42,Arm=.35,Fore=.28,Hand=.25,Leg=.42,Shin=.3,Foot=.25)
class Le(Bip):
    attack=Bip.swipe
    def extra(s,kind,t,h):
        tr,hd,back,w=s.trail(kind,t,h); f=st(.3,.55,t) if kind=='faint' else 0; r={}
        r['Cape1']=(-.6*tr+.35*back+.6*w(0)-16*f,0,.5*w(.2)); r['Cape2']=(.3*back+.8*w(.15)-6*f,0,.6*w(.3))
        for i in range(4): r[f'Charm{i}']=(-(tr+hd)+2*w(.1*i)-80*f,0,1.8*w(.25+.13*i))
        return r
Q=Le(B,[(-.85,-.7),(.25,-.7)],RAD,pose=dict(Hips=0,Spine=0,Chest=0,Neck=0,Head=0),al=(2,4,8,4,0),T=1.5,S=1.7,D=.62,lift=.45,RT=.8,RS=3.,RD=.38,rlift=.7,drop=.18,swing=24,rswing=40,lean=16,heavy=.8,lie=.95,hop=1.1,fist=.35,tip=.35,at=(1.2,1.3,1.5,1.8))
solve=Q.base
def weights(V,names,H,T):    # длинные пальцы висят у ног: руку и ногу делим по месту, а не по близости
    W=Q.weights(V,names,H,T); arm=(abs(V[:,0])>1.38)&(V[:,2]<4.); a=np.array([n[:-1] in('Arm','Fore','Hand') for n in names]); W=W*np.where(arm[:,None],a,~a|(V[:,2:]>4)); return W/W.sum(1,keepdims=True)
def fix(V,W,names):
    k=(st(1.0,.7,V[:,2])*(abs(V[:,0])<1.35))[:,None]; W=W*(1-k)+np.where((V[:,0]>0)[:,None],one(names,'FootL'),one(names,'FootR'))*k; return W/W.sum(1,keepdims=True)
def bind(o,v,near,inv,names):
    n=len(v); x,y,z=v.T; O=lambda q: one(names,q)
    if o in('Eyes','Skull','Antlers'): return np.tile(O('Head'),(n,1))
    if o=='JawBone': return np.tile(O('Jaw'),(n,1))
    if o=='Heart': return np.tile(O('Chest'),(n,1))
    if o in('Ropes','Charms'): return islands(v,inv,lambda q,i: O(f'Charm{min(range(4),key=lambda k: np.hypot(*(q.mean(0)[:2]-A(*HG[k][0])[:2])))}'))
    if o=='Cloak': a=st(4.9,4.2,z)[:,None]; b=st(3.7,2.6,z)[:,None]; return O('Chest')*(1-a)+(O('Cape1')*(1-b)+O('Cape2')*b)*a
    if o=='Mantle':
        s=(x>0)[:,None]; a=st(.7,1.1,abs(x))[:,None]; b=st(4.9,4.3,z)[:,None]*st(1.3,1.6,abs(x))[:,None]*.6; return O('Chest')*(1-a)+a*np.where(s,O('ClavL')*(1-b)+O('ArmL')*b,O('ClavR')*(1-b)+O('ArmR')*b)
    return near(v)
ANIMS=Q.anims(3.6); SPEED=Q.SPEED; CAM=(4.3,36)
