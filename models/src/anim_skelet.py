# Скелет и движения скелета-стража: идёт строем, рубит мечом, прикрываясь щитом; султан из огня вьётся следом
from rigkit import *
from skelet import SH,EL,WR,HA,LG,SW
B={'Hips':(None,(0,.1,2.45),(0,.15,2.85)),'Spine':('Hips',(0,.15,2.85),(0,.18,3.25)),'Chest':('Spine',(0,.18,3.25),(0,.08,4.1)),'Neck':('Chest',(0,.08,4.15),(0,0,4.5)),'Head':('Neck',(0,0,4.5),(0,-.05,5.4)),'Jaw':('Head',(0,-.06,4.6),(0,-.6,4.18)),
 'SkirtF':('Hips',(0,-.33,2.6),(0,-.42,1.3)),'SkirtB':('Hips',(0,.36,2.6),(0,.5,1.3)),'Flame':('Head',(0,.1,5.4),(0,.4,6.3))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.08,-.2,3.95),(.66,.02,4.0)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(1.12,-.5,2.3)),('Leg','Hips',LG[0],LG[1]),('Shin','Leg',LG[1],LG[2]),('Foot','Shin',LG[2],(.45,-.4,.08))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
B['Sword']=('HandR',tuple(SW),tuple(SW+A(0,0,1)))
BONES,SMOOTH,FPS=B,1,30
RAD=dict(Hips=.4,Spine=.3,Chest=.5,Neck=.12,Head=.5,Clav=.1,Arm=.14,Fore=.13,Hand=.12,Leg=.17,Shin=.15,Foot=.15)
class Sk(Bip):
    def extra(s,kind,t,h):
        tr,hd,back,w=s.trail(kind,t,h); f=st(.3,.6,t) if kind=='faint' else 0
        d={'idle':16,'walk':20,'run':70,'attack':key(t,(0,.32,.46,.56,.72,1),(16,-46,20,104,112,16)),'cast':key(t,(0,.32,.46,.74,1),(16,-10,62,58,16)),'buff':key(t,(0,.3,.72,1),(16,2,2,16)),'ult':key(t,(0,.2,.42,.52,.58,.76,1),(16,50,-60,50,104,98,16)),'faint':16+76*f}.get(kind,16)
        return dict(Sword=s.held(h,'R',d),SkirtF=(-.7*tr+{'run':-26,'walk':-6}.get(kind,0)+w(0)-6*f,0,0),SkirtB=(-.6*tr+{'run':34,'walk':10}.get(kind,0)+w(.1)-10*f,0,0),Flame=(-.7*(tr+hd)-.5*back+1.5*w(.1)+6*S_(t*(6 if kind!='idle' else 3))*(1-f)+55*f,0,2*w(.3)))
Q=Sk(B,[(-.62,-.3),(.24,-.3)],RAD,pose=dict(Hips=3,Spine=2,Chest=2,Neck=0,Head=-5),al=(14,10,34,0,0),ar=(16,8,46,0,0),T=.9,S=1.35,D=.58,lift=.42,RT=.56,RS=2.1,RD=.34,rlift=.55,drop=.08,swing=20,rswing=36,lean=14,lie=.42,jaw=1.1,fist=.2,tip=.12,at=(1.1,1.1,1.3,1.6))
solve=Q.base
def weights(V,names,H,T):
    W=Q.weights(V,names,H,T); arm=(cone(sym(V),SH,EL,.2,.2)<0)|(cone(sym(V),EL,HA,.24,.24)<0)|(np.abs(V[:,0])>.86)&(cone(sym(V),WR,(1.12,-.5,2.3),.36,.36)<0); a=np.array([n[:-1] in('Arm','Fore','Hand') for n in names]); W=W*np.where(arm[:,None],a,~a)+1e-12; return W/W.sum(1,keepdims=True)
def fix(V,W,names):
    k=st(4.32,4.42,V[:,2])[:,None]; return W*(1-k)+one(names,'Head')*k
def bind(o,v,near,inv,names):
    n=len(v); x,y,z=v.T; O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1))
    if o in('Sword','Runes'): return T_('Sword')
    if o=='Shield': return T_('ForeL')
    if o=='JawBone': return T_('Jaw')
    if o=='Eyes': return T_('Head')
    if o=='Fire': a=st(5.4,6.0,z)[:,None]; return np.where((z>4.6)[:,None],O('Head')*(1-a)+O('Flame')*a,O('Chest'))
    if o=='Armor':
        def f(q,i): c=q.mean(0); s='L' if c[0]>0 else 'R'; return O('Head' if c[2]>4.4 else 'Clav'+s if c[2]>3.4 and abs(c[0])>.4 else 'Hips' if abs(c[0])<.3 else 'Fore'+s if abs(c[0])>.7 else 'Shin'+s)
        return islands(v,inv,f)
    if o=='Cloth': a=st(2.55,2.0,z)[:,None]; b=st(-.2,.25,y)[:,None]; return O('Hips')*(1-a)+a*(O('SkirtF')*(1-b)+O('SkirtB')*b)
    return near(v)
ANIMS=Q.anims(2.6); SPEED=Q.SPEED; CAM=(3.2,24)
