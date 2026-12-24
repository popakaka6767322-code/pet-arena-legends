# Скелет и движения владыки пламени: идёт, не торопясь, расправляет крылья, рубит пламенным мечом, в особой взлетает и обрушивается
from rigkit import *
from demon import SH,EL,WR,HA,LG,SW,HC,WS,WW,TL
B={'Hips':(None,(0,.12,3.0),(0,.1,3.4)),'Spine':('Hips',(0,.1,3.4),(0,.1,4.0)),'Chest':('Spine',(0,.1,4.0),(0,.05,5.0)),'Neck':('Chest',(0,.05,5.05),(0,-.4,5.5)),'Head':('Neck',(0,-.4,5.5),(0,-1.2,5.85)),'Jaw':('Head',(0,-.75,5.42),(0,-1.3,5.2)),
 'SkirtF':('Hips',(0,-.52,3.05),(0,-.7,1.3)),'SkirtB':('Hips',(0,.62,3.05),(0,.95,1.6))}
for i in range(4): B[f'Tail{i+1}']=('Hips' if i==0 else f'Tail{i}',TL[i+(i>0)*0][:3],TL[i+1][:3])
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.25,.1,4.9),(1.25,.1,5.0)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(2.05,-.6,2.05)),('Leg','Hips',LG[0],LG[1]),('Shin','Leg',LG[1],LG[2]),('Foot','Shin',LG[2],(.84,-.6,.12)),('Wing','Chest',WS,WW),('Fan','Wing',WW,(4.4,1.9,4.6))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin','Wing') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
B['Sword']=('HandR',tuple(SW),tuple(SW+A(0,0,1)))
BONES,SMOOTH,FPS=B,4,30
RAD=dict(Hips=.6,Spine=.55,Chest=.85,Neck=.45,Head=.5,Clav=.5,Arm=.45,Fore=.36,Hand=.28,Leg=.5,Shin=.34,Foot=.28,Tail1=.34,Tail2=.24,Tail3=.18,Tail4=.13)
class De(Bip):
    def extra(s,kind,t,h):
        tr,hd,back,w=s.trail(kind,t,h); f=st(.35,.62,t) if kind=='faint' else 0; b=S_(t); c=kind in('idle','walk'); r={}
        o,u={'idle':(4*b,3*b),'walk':(-4,4*S_(t,2)),'run':(12+10*S_(t,2),8*S_(t,2)),'attack':(key(t,(0,.32,.48,.6,1),(0,26,-22,-24,0)),0),'hit':(24*sin(np.pi*t),0),'cast':(key(t,(0,.32,.46,.74,1),(0,-26,34,28,0)),0),'buff':(key(t,(0,.3,.72,1),(0,34,34,0))+5*S_(t*8)*st(.25,.35,t)*st(.85,.7,t),0),
          'ult':(key(t,(0,.2,.32,.42,.54,.62,.78,1),(0,-24,44,-20,46,18,8,0)),0),'faint':(-12*f,0)}[kind]
        for q,x in (('L',1),('R',-1)): r['Wing'+q]=(-6*f,-x*o*.7,x*(o*.5)); r['Fan'+q]=(0,-x*(o*.4+u),x*o*.3)
        d={'idle':12+1.5*b,'walk':14,'run':60,'attack':key(t,(0,.32,.46,.56,.72,1),(12,-56,20,100,106,12)),'cast':key(t,(0,.32,.46,.74,1),(12,-10,52,48,12)),'buff':key(t,(0,.3,.72,1),(12,-8,-8,12)),'ult':key(t,(0,.2,.42,.52,.58,.76,1),(12,50,-66,44,100,96,12)),'faint':12+78*f}.get(kind,12)
        g=-.75*tr; y=S_(t,1,-.1)*c; r.update(Sword=s.held(h,'R',d),SkirtF=(-.7*tr+{'run':-26,'walk':-6}.get(kind,0)+w(0)-6*f,0,0),SkirtB=(-.6*tr+{'run':34,'walk':10}.get(kind,0)+w(.1)-10*f,0,0),
            Tail1=(g+3*b*(kind=='idle')+{'run':22,'walk':6}.get(kind,0)+24*f,0,9*y+w(0)),Tail2=(w(.1)+8*f+{'run':8}.get(kind,0),0,13*S_(t,1,-.22)*c+w(.2)),Tail3=(w(.2)-6*f,0,15*S_(t,1,-.35)*c+w(.3)),Tail4=(w(.3)-6*f,0,16*S_(t,1,-.48)*c+w(.4))); return r
Q=De(B,[(-1.62,-.93),(.24,-.93)],RAD,pose=dict(Hips=2,Spine=2,Chest=2,Neck=0,Head=-2),al=(8,12,26,6,0),ar=(12,10,30,0,0),T=1.35,S=1.8,D=.62,lift=.42,RT=.7,RS=3.0,RD=.36,rlift=.6,drop=.12,swing=20,rswing=34,lean=18,heavy=1,lie=.95,jaw=.9,fist=.35,tip=.3,tailz=.24,hop=1.3,at=(1.25,1.3,1.4,1.9))
solve=Q.base
def weights(V,names,H,T):
    W=Q.weights(V,names,H,T); p=sym(V); arm=(cone(p,(1.62,.26,4.2),EL,.5,.38)<0)|(cone(p,EL,WR,.52,.42)<0)|((p[:,0]>1.62)&(p[:,2]<3.4)&(V[:,1]<1.0)); a=np.array([n[:-1] in('Arm','Fore','Hand') for n in names]); W=W*np.where(arm[:,None],a,~a|(V[:,2:]>3.9))+1e-12; return W/W.sum(1,keepdims=True)
def fix(V,W,names):
    p=sym(V); k=st(3.5,3.8,V[:,1])[:,None]; W=W*(1-k)+one(names,'Tail4')*k; k=st(5.3,5.5,V[:,2]+.35*(-V[:,1]-.5))*(p[:,0]<1.15)*st(.35,.1,V[:,1]-.6*(V[:,2]>5.7)); W=W*(1-k[:,None])+one(names,'Head')*k[:,None]
    k=(st(.75,.5,V[:,2])*(V[:,1]<.8)*(p[:,0]>.3))[:,None]; W=W*(1-k)+np.where((V[:,0]>0)[:,None],one(names,'FootL'),one(names,'FootR'))*k; return W/W.sum(1,keepdims=True)
def bind(o,v,near,inv,names):
    n=len(v); x,y,z=v.T; O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1)); s=(x>0)[:,None]
    if o in('Sword','Core'): return T_('Sword')
    if o=='Eyes': return T_('Head')
    if o=='JawBone': return T_('Jaw')
    if o=='Runes': return T_('Chest')
    if o=='Horns':
        def f(q,i): c=q.mean(0); return O('Tail4' if c[1]>3 else 'Head' if c[2]>4 else 'Foot'+('L' if c[0]>0 else 'R'))
        return islands(v,inv,f)
    if o=='Flames': return islands(v,inv,lambda q,i: O('Sword' if q[:,0].mean()<-1.5 else 'Head' if q[:,2].min()>5.7 else 'Chest'))
    if o=='Cloth': a=st(3.0,2.4,z)[:,None]; b=st(-.2,.25,y)[:,None]; return O('Hips')*(1-a)+a*(O('SkirtF')*(1-b)+O('SkirtB')*b)
    if o=='Armor':
        def f(q,i): c=q.mean(0); q_='L' if c[0]>0 else 'R'; return O('Clav'+q_ if c[2]>4.3 else 'Shin'+q_ if c[2]<2.0 else 'Hips' if abs(c[0])<1.2 else 'Fore'+q_)
        return islands(v,inv,f)
    if o=='Wings': u=A(*WW)-A(*WS); p=sym(v); a=st(-.2,.7,(p-A(*WW))@A(.62,.1,-.75))[:,None]*st(.5,1.4,p[:,0])[:,None]; W=np.where(s,O('WingL'),O('WingR')); return W*(1-a)+a*np.where(s,O('FanL'),O('FanR'))
    return near(v)
ANIMS=Q.anims(3.2); SPEED=Q.SPEED; CAM=(4.0,40)
