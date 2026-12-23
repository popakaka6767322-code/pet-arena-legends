# Скелет и движения минотавра: тяжёлая поступь, бег с наклонённой головой, рубит секирой сверху
from rigkit import *
from minotaur import SH,EL,WR,HA,LG,AX,HC
B={'Hips':(None,(0,.12,2.8),(0,.1,3.2)),'Spine':('Hips',(0,.1,3.2),(0,.1,3.75)),'Chest':('Spine',(0,.1,3.75),(0,.05,4.7)),'Neck':('Chest',(0,.05,4.75),(0,-.6,5.15)),'Head':('Neck',(0,-.6,5.15),(0,-1.9,5.1)),'Jaw':('Head',(0,-1.1,4.95),(0,-2.0,4.68)),
 'SkirtF':('Hips',(0,-.5,2.85),(0,-.66,1.4)),'SkirtB':('Hips',(0,.62,2.85),(0,.8,1.6)),'Tail1':('Hips',(0,.62,2.9),(0,1.2,2.6)),'Tail2':('Tail1',(0,1.2,2.6),(0,1.62,1.9)),'Tail3':('Tail2',(0,1.62,1.9),(0,1.75,.9))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.25,.1,4.55),(1.2,.1,4.65)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(1.95,-.6,1.95)),('Leg','Hips',LG[0],LG[1]),('Shin','Leg',LG[1],LG[2]),('Foot','Shin',LG[2],(.73,-.1,.08))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
B['Axe']=('HandR',tuple(AX),tuple(AX+A(0,0,1)))
BONES,SMOOTH,FPS=B,4,30
RAD=dict(Hips=.6,Spine=.58,Chest=.85,Neck=.55,Head=.5,Clav=.5,Arm=.45,Fore=.36,Hand=.28,Leg=.5,Shin=.34,Foot=.24)
class Mi(Bip):
    def extra(s,kind,t,h):
        tr,hd,back,w=s.trail(kind,t,h); f=st(.3,.6,t) if kind=='faint' else 0; c=kind in('idle','walk')
        d={'idle':10+1.5*S_(t),'walk':12,'run':58,'attack':key(t,(0,.32,.46,.56,.72,1),(10,-58,20,100,106,10)),'cast':key(t,(0,.32,.46,.74,1),(10,-14,40,36,10)),'buff':key(t,(0,.3,.72,1),(10,-6,-6,10)),'ult':key(t,(0,.2,.42,.52,.58,.76,1),(10,50,-70,40,98,94,10)),'faint':10+80*f}.get(kind,10)
        return dict(Axe=s.held(h,'R',d),SkirtF=(-.7*tr+{'run':-26,'walk':-6}.get(kind,0)+w(0)-6*f,0,0),SkirtB=(-.6*tr+{'run':34,'walk':10}.get(kind,0)+w(.1)-10*f,0,0),
            Tail1=(-.5*tr+{'run':34}.get(kind,0)+20*f,0,(12*S_(t,1,-.1) if c else w(0))),Tail2=({'run':20}.get(kind,0)+w(.1)+20*f,0,(16*S_(t,1,-.25) if c else w(.2))),Tail3=({'run':18}.get(kind,0)+w(.2),0,(18*S_(t,1,-.4) if c else w(.3))))
Q=Mi(B,[(-.95,-.82),(-.05,-.82)],RAD,pose=dict(Hips=3,Spine=3,Chest=3,Neck=2,Head=-4),al=(6,8,22,4,0),ar=(10,8,26,0,0),T=1.2,S=1.7,D=.6,lift=.42,RT=.62,RS=2.9,RD=.35,rlift=.65,drop=.12,swing=20,rswing=34,lean=22,heavy=1,lie=.72,jaw=.8,fist=.35,tip=.3,tailz=.25,hop=.9,at=(1.2,1.2,1.3,1.7))
solve=Q.base
def weights(V,names,H,T):
    W=Q.weights(V,names,H,T); p=sym(V); arm=(cone(p,(1.55,.24,3.95),EL,.5,.36)<0)|(cone(p,EL,WR,.5,.4)<0)|((p[:,0]>1.55)&(p[:,2]<3.2)); a=np.array([n[:-1] in('Arm','Fore','Hand') for n in names]); W=W*np.where(arm[:,None],a,~a|(V[:,2:]>3.7))+1e-12; return W/W.sum(1,keepdims=True)
def fix(V,W,names):
    p=sym(V); k=((V[:,1]<-1.0)&(V[:,2]>4.65)|(V[:,2]>5.2)&(V[:,1]<-.75)&(p[:,0]<1.2))*st(-.85,-1.2,V[:,1]); return W*(1-k[:,None])+one(names,'Head')*k[:,None]
def bind(o,v,near,inv,names):
    n=len(v); x,y,z=v.T; O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1)); s=(x>0)[:,None]
    if o in('Axe','Runes'): return T_('Axe')
    if o in('Eyes','Horns'): return T_('Head')
    if o=='JawBone': return T_('Jaw')
    if o=='Hoofs': return np.where(s,O('FootL'),O('FootR'))
    if o=='Cloth': a=st(2.8,2.2,z)[:,None]; b=st(-.2,.25,y)[:,None]; return O('Hips')*(1-a)+a*(O('SkirtF')*(1-b)+O('SkirtB')*b)
    if o=='Armor':
        def f(q,i): c=q.mean(0); q_='L' if c[0]>0 else 'R'; return O('Head' if c[1]<-1.5 else 'Clav'+q_ if c[2]>3.9 else 'Hips' if abs(c[0])<1.2 else 'Fore'+q_)
        return islands(v,inv,f)
    if o=='Mane':
        def f(q,i):
            c=q.mean(0)
            if c[1]>1.0 and c[2]<3.4: a=st(2.75,2.4,q[:,2])[:,None]; b=st(2.1,1.7,q[:,2])[:,None]; return O('Tail1')*(1-a)+a*(O('Tail2')*(1-b)+O('Tail3')*b)
            q_='L' if c[0]>0 else 'R'
            return O('Foot'+q_) if c[2]<.65 else O('Shin'+q_) if c[2]<2 else None
        R=near(v)
        for i in range(inv.max()+1):
            m=inv==i; g=f(v[m],m)
            if g is not None: R[m]=g
        return R
    return near(v)
ANIMS=Q.anims(2.9); SPEED=Q.SPEED; CAM=(3.6,29)
