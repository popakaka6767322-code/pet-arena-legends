# Скелет и движения ледяного великана: ходит вразвалку, бьёт глыбой сверху. Удары общие с минотавром
from rigkit import *
from anim_minotaur import Mi
from giant import SH,EL,WR,LG,CB,HC
B={'Hips':(None,(0,.08,2.75),(0,.08,3.2)),'Spine':('Hips',(0,.08,3.2),(0,.06,3.8)),'Chest':('Spine',(0,.06,3.8),(0,.05,4.75)),'Neck':('Chest',(0,.05,4.8),(0,-.25,5.2)),'Head':('Neck',(0,-.25,5.2),(0,-.45,6.1)),'SkirtF':('Hips',(0,-.6,2.95),(0,-.85,1.6)),'SkirtB':('Hips',(0,.62,2.95),(0,.85,1.6))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.25,.1,4.55),(1.2,.1,4.65)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(1.95,-.6,1.95)),('Leg','Hips',LG[0],LG[1]),('Shin','Leg',LG[1],LG[2]),('Foot','Shin',LG[2],(.76,-.5,.12))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
B['Axe']=('HandR',tuple(CB),tuple(CB+A(0,0,1)))
BONES,SMOOTH,FPS=B,4,30
RAD=dict(Hips=.72,Spine=.72,Chest=.9,Neck=.5,Head=.5,Clav=.5,Arm=.46,Fore=.4,Hand=.3,Leg=.55,Shin=.4,Foot=.34)
class Gi(Mi):
    def extra(s,kind,t,h): return {n:v for n,v in Mi.extra(s,kind,t,h).items() if n[:4]!='Tail'}
Q=Gi(B,[(-1.04,-.62),(.2,-.62)],RAD,pose=dict(Hips=2,Spine=2,Chest=3,Neck=2,Head=-4),al=(4,12,24,4,0),ar=(10,12,28,0,0),T=1.4,S=1.6,D=.62,lift=.38,RT=.78,RS=2.6,RD=.37,rlift=.55,drop=.1,swing=20,rswing=30,lean=16,heavy=1.3,lie=.85,fist=.35,tip=.5,hop=.9,at=(1.3,1.3,1.4,1.9))
solve=Q.base
def weights(V,names,H,T):
    W=Q.weights(V,names,H,T); p=sym(V); arm=(cone(p,(1.56,.24,3.92),EL,.5,.4)<0)|(cone(p,EL,WR,.55,.45)<0)|((p[:,0]>1.55)&(p[:,2]<3.2)); arm&=p[:,0]>1.14; a=np.array([n[:-1] in('Arm','Fore','Hand') for n in names]); W=W*np.where(arm[:,None],a,~a|(V[:,2:]>3.75))+1e-12; return W/W.sum(1,keepdims=True)
def fix(V,W,names):
    p=sym(V); k=st(5.05,5.25,V[:,2]-.3*(V[:,1]+.3))[:,None]*(p[:,:1]<.75); W=W*(1-k)+one(names,'Head')*k; f=st(.62,.42,V[:,2])[:,None]*(p[:,:1]<1.5); return W*(1-f)+np.where(V[:,:1]>0,one(names,'FootL'),one(names,'FootR'))*f
def bind(o,v,near,inv,names):
    n=len(v); x,y,z=v.T; O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1)); s=(x>0)[:,None]; L=lambda q: np.where(s,O(q+'L'),O(q+'R'))
    if o in('Club','ClubIce'): return T_('Axe')
    if o=='Eyes': return T_('Head')
    if o=='Ice': return islands(v,inv,lambda q,i: O('Head') if q[:,1].mean()<-.7 or q[:,2].max()>6.0 or abs(q[:,0].mean())<.45 and q[:,2].mean()>5.7 else O('Chest') if abs(q[:,0].mean())<.9 else O('Clav'+('L' if q[:,0].mean()>0 else 'R')))
    if o=='Armor': return islands(v,inv,lambda q,i: O('Hips') if abs(q[:,0].mean())<1.2 else O('Fore'+('L' if q[:,0].mean()>0 else 'R')))
    if o=='Fur':
        a=st(2.9,2.3,z)[:,None]; b=st(-.25,.3,y)[:,None]; l=st(-.3,.3,x)[:,None]; sk=O('Hips')*(1-a)+a*(.6*(O('SkirtF')*(1-b)+O('SkirtB')*b)+.4*(O('LegL')*l+O('LegR')*(1-l))); c=st(.7,1.2,abs(x))[:,None]; cape=O('Chest')*(1-c)+L('Clav')*c; ax=abs(x)
        return np.where((z>3.5)[:,None],cape,np.where(((ax>1.33)&(z>2))[:,None],L('Fore'),np.where((z<1.36)[:,None],L('Shin'),sk)))
    return near(v)
ANIMS=Q.anims(3.1); SPEED=Q.SPEED; CAM=(3.8,31)
