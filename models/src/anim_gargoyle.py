# Скелет и движения горгульи: тяжёлый шаг, крылья сложены, в прыжке и заклинании раскрываются; рвёт когтями
from rigkit import *
from gargoyle import SH,EL,WR,HA,LG,WS,WW
B={'Hips':(None,(0,.12,2.45),(0,.1,2.85)),'Spine':('Hips',(0,.1,2.85),(0,.1,3.3)),'Chest':('Spine',(0,.1,3.3),(0,.05,4.1)),'Neck':('Chest',(0,.05,4.1),(0,-.3,4.45)),'Head':('Neck',(0,-.3,4.45),(0,-1.0,4.6)),'Jaw':('Head',(0,-.42,4.32),(0,-1.05,4.16)),
 'Tail1':('Hips',(0,.4,2.4),(0,1.25,1.4)),'Tail2':('Tail1',(0,1.25,1.4),(0,2.1,.75)),'Tail3':('Tail2',(0,2.1,.75),(0,3.0,1.2))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.2,.1,4.0),(.85,.1,4.05)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(1.52,-.55,1.35)),('Leg','Hips',LG[0],LG[1]),('Shin','Leg',LG[1],LG[2]),('Foot','Shin',LG[2],(.66,-.5,.1)),('Wing','Chest',WS,WW),('Fan','Wing',WW,(2.9,1.4,3.6))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin','Wing') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
BONES,SMOOTH,FPS=B,4,30
RAD=dict(Hips=.5,Spine=.42,Chest=.62,Neck=.36,Head=.45,Clav=.4,Arm=.3,Fore=.24,Hand=.24,Leg=.38,Shin=.24,Foot=.2,Tail1=.24,Tail2=.16,Tail3=.12)
class Ga(Bip):
    attack=Bip.swipe
    def extra(s,kind,t,h):
        tr,hd,back,w=s.trail(kind,t,h); f=st(.35,.62,t) if kind=='faint' else 0; b=S_(t); r={}
        o,u={'idle':(0+4*b,2*b),'walk':(-6,3*S_(t,2)),'run':(8+10*S_(t,2),6*S_(t,2)),'attack':(key(t,(0,.3,.5,.62,1),(0,30,-24,-28,0)),0),'hit':(26*sin(np.pi*t),0),'cast':(key(t,(0,.32,.46,.74,1),(0,-30,34,28,0)),0),'buff':(key(t,(0,.3,.72,1),(0,38,38,0))+5*S_(t*8)*st(.25,.35,t)*st(.85,.7,t),0),
          'ult':(key(t,(0,.2,.32,.42,.54,.62,.78,1),(0,-26,46,-20,50,20,10,0)),0),'faint':(-14*f,0)}[kind]   # o: раскрытие, u: взмах кистью
        for q,x in (('L',1),('R',-1)): r['Wing'+q]=(-8*f,-x*o*.8,x*(o*.5)); r['Fan'+q]=(0,-x*(o*.5+u),x*o*.3)
        g=-.75*tr; L=24*f
        r['Tail1']=(g+3*b*(kind=='idle')+{'run':22,'walk':6}.get(kind,0)+L,0,10*S_(t,1,-.1)*(kind in('idle','walk'))+w(0)); r['Tail2']=(w(.1)+10*f+{'run':8}.get(kind,0),0,14*S_(t,1,-.25)*(kind in('idle','walk'))+w(.2)); r['Tail3']=(w(.2)-8*f,0,16*S_(t,1,-.4)*(kind in('idle','walk'))+w(.3)); return r
Q=Ga(B,[(-1.15,-.76),(.08,-.76)],RAD,pose=dict(Hips=0,Spine=0,Chest=0,Neck=0,Head=0),al=(6,8,20,4,0),T=1.15,S=1.55,D=.6,lift=.42,RT=.66,RS=2.7,RD=.35,rlift=.6,drop=.14,swing=22,rswing=36,lean=18,heavy=.6,lie=.86,hop=1.45,tailz=.3,fist=.3,tip=.12,at=(1.1,1.2,1.3,1.7))
solve=Q.base
def weights(V,names,H,T):
    W=Q.weights(V,names,H,T); p=sym(V); arm=(cone(p,(1.12,.25,3.5),EL,.36,.36)<0)|(cone(p,EL,WR,.4,.4)<0)|((p[:,0]>1.0)&(p[:,2]<3.2)&(p[:,2]>1.0)); a=np.array([n[:-1] in('Arm','Fore','Hand') for n in names]); W=W*np.where(arm[:,None],a,~a|(V[:,2:]>3.3))+1e-12; return W/W.sum(1,keepdims=True)
def fix(V,W,names):
    k=(st(.7,.45,V[:,2])*(V[:,1]<.75)*(abs(V[:,0])>.25))[:,None]; W=W*(1-k)+np.where((V[:,0]>0)[:,None],one(names,'FootL'),one(names,'FootR'))*k; return W/W.sum(1,keepdims=True)
def bind(o,v,near,inv,names):
    n=len(v); x,y,z=v.T; O=lambda q: one(names,q); s=(x>0)[:,None]
    if o in('Eyes',): return np.tile(O('Head'),(n,1))
    if o=='JawBone': return np.tile(O('Jaw'),(n,1))
    if o=='Runes': return np.tile(O('Chest'),(n,1))
    if o=='Horns': return islands(v,inv,lambda q,i: O('Jaw' if q[:,2].min()<4.25 and q[:,2].max()<4.45 and q[:,2].mean()>4.27 else 'Head'))
    if o=='Irons': return islands(v,inv,lambda q,i: O('Neck' if q[:,2].mean()>3.6 else 'Fore'+('L' if q[:,0].mean()>0 else 'R')))
    if o=='Wings':
        u=A(*WW)-A(*WS); p=sym(v); a=st(-.15,.5,(p-A(*WW))@A(.62,.1,-.75))[:,None]*st(.25,.9,p[:,0])[:,None]; W=np.where(s,O('WingL'),O('WingR')); return W*(1-a)+a*np.where(s,O('FanL'),O('FanR'))
    return near(v)
ANIMS=Q.anims(3.); SPEED=Q.SPEED; CAM=(3.3,27)
