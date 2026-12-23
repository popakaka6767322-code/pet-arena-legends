# Скелет и движения феи-стражницы: всё время в воздухе, крылья машут, копьё колет и мечет свет
from rigkit import *
from fairy import SH,EL,WR,HA,SP,WO,Wa
B={'Hips':(None,(0,.05,2.35),(0,.05,2.65)),'Spine':('Hips',(0,.05,2.65),(0,.02,3.1)),'Chest':('Spine',(0,.02,3.1),(0,0,3.95)),'Neck':('Chest',(0,.02,4.0),(0,-.03,4.35)),'Head':('Neck',(0,-.03,4.35),(0,-.05,5.1)),
 'SkirtF':('Hips',(0,-.3,2.55),(0,-.6,1.7)),'SkirtB':('Hips',(0,.33,2.55),(0,.65,1.7)),'Hair':('Head',(0,.3,4.8),(0,.7,3.5))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.1,.0,3.85),(.45,.02,3.9)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(.94,-.42,2.35)),('Leg','Hips',(.2,.05,2.3),(.26,-.1,1.5)),('Shin','Leg',(.26,-.1,1.5),(.27,.14,.5)),('Foot','Shin',(.27,.14,.5),(.29,-.16,.1)),
        ('Top','Chest',WO,WO+A(1.5*cos(Wa),1.5*sin(Wa),1.2)),('Low','Chest',WO-A(0,0,.1),WO+A(1.2*cos(Wa),1.2*sin(Wa),-1.1))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
B['Spear']=('HandR',tuple(SP),tuple(SP+A(0,0,1.)))
BONES,SMOOTH,FPS=B,3,30
RAD=dict(Hips=.36,Spine=.3,Chest=.4,Neck=.17,Head=.45,Clav=.2,Arm=.17,Fore=.13,Hand=.12,Leg=.24,Shin=.17,Foot=.12)
class Fa(Bip):
    beats={'idle':7,'walk':4,'run':4,'attack':3,'hit':1,'cast':4,'buff':5,'ult':5,'faint':0}
    def extra(s,kind,t,h):
        tr,hd,back,w=s.trail(kind,t,h); n=s.beats[kind]; b=S_(t,n); c=S_(t,n,-.12); f=st(0,.35,t) if kind=='faint' else 0
        d={'idle':4,'walk':24,'run':64,'attack':key(t,(0,.3,.46,.56,.74,1),(4,70,88,90,86,4)),'cast':key(t,(0,.32,.46,.74,1),(4,-16,46,42,4)),'buff':key(t,(0,.3,.72,1),(4,0,0,4)),'ult':key(t,(0,.2,.42,.54,.6,.78,1),(4,20,120,140,140,110,4)),'faint':4+80*st(.2,.6,t)}.get(kind,4)
        r=dict(Spear=s.held(h,'R',d),SkirtF=(-.4*tr+{'run':12,'walk':4}.get(kind,0)+w(0)-20*f,0,0),SkirtB=(-.4*tr+{'run':16,'walk':6}.get(kind,0)+w(.1)-26*f,0,0),Hair=(-.7*(tr+hd)+.4*back+w(.15)-24*f,0,.5*w(.3)))
        a=(16+26*b)*(1-f)-30*f; l=(12+22*c)*(1-f)-26*f; g=6*c*(1-f)
        for q,x in (('L',1),('R',-1)): r['Top'+q]=(0,-g*x,x*a); r['Low'+q]=(0,-g*x*.6,x*l)   # назад и вперёд вокруг спины
        return r
    def attack(s,t):   # отлетела, пронзила копьём
        k=lambda *v: key(t,(0,.3,.46,.56,.74,1),v); al,ar=s.al,s.ar
        return s.pose('attack',t,dict(Hips=(k(0,-6,22,26,18,0),0,k(0,-30,18,24,14,0)),Spine=(k(0,-2,6,8,6,0),0,k(0,-14,10,12,8,0)),Chest=(0,0,k(0,-16,14,18,10,0)),Head=(k(0,4,-20,-24,-16,0),0,k(0,52,-34,-44,-26,0))),
            (k(al[0],70,-10,-30,-10,al[0]),k(al[1],20,40,46,30,al[1]),k(al[2],20,30,30,30,al[2]),0,0),(k(ar[0],-34,60,84,70,ar[0]),k(ar[1],24,14,4,8,ar[1]),k(ar[2],84,30,2,10,ar[2]),0,0),(0,k(0,.6,-1.0,-1.5,-1.2,0),k(0,.25,-.1,-.2,-.1,0)))
    def ult(s,t):   # взлетела и метнула вниз сноп света, копьё остаётся в руке
        k=lambda *v: key(t,(0,.2,.42,.54,.6,.78,1),v); al,ar=s.al,s.ar; q=S_(t*10)*st(.55,.6,t)*st(.8,.65,t)
        return s.pose('ult',t,dict(Hips=(k(0,16,-14,22,30,22,0),0,k(0,0,-20,10,14,8,0)),Spine=k(0,8,-10,8,10,8,0),Chest=(k(0,6,-12,8,10,8,0),0,k(0,0,-14,8,10,6,0)),Head=(k(0,-14,10,-10,-16,-12,0),0,k(0,0,24,-10,-14,-8,0))),
            (k(al[0],-10,80,40,20,10,al[0]),k(al[1],20,50,50,50,30,al[1]),k(al[2],50,10,20,24,30,al[2]),0,0),(k(ar[0],-10,150,110,84,60,ar[0]),k(ar[1],16,24,8,2,4,ar[1]),k(ar[2],50,60,14,6,14,ar[2]),0,0),(0,k(0,.1,.3,-.4,-.6,-.4,0),k(0,-.5,2.1,1.8,1.6,.9,0)+.05*q))
Q=Fa(B,[(-.32,-.42),(.1,-.45)],RAD,pose=dict(Hips=4,Spine=0,Chest=0,Neck=0,Head=-4),al=(6,22,26,0,0),ar=(20,12,40,0,0),T=1.3,RT=1.,lean=12,fly=1.5,lie=.5,fist=.12,tip=.1,at=(1.1,1.2,1.3,1.6))
solve=Q.base; weights=Q.weights
def fix(V,W,names):
    k=st(4.25,4.45,V[:,2])[:,None]; W=W*(1-k)+one(names,'Head')*k; return W/W.sum(1,keepdims=True)
def bind(o,v,near,inv,names):
    n=len(v); x,y,z=v.T; O=lambda q: one(names,q)
    if o in('Eyes','Crown'): return np.tile(O('Head'),(n,1))
    if o=='Spear': return np.tile(O('Spear'),(n,1))
    if o=='Crystal': return islands(v,inv,lambda q,i: O('Head' if q[:,2].mean()>5.5 and abs(q[:,0].mean())<.6 else 'Spear' if q[:,2].mean()>4.2 else 'Chest' if q[:,2].mean()>3 else 'Hips'))
    if o=='Hair': k=(st(4.7,3.9,z)*st(.05,.3,y))[:,None]; return O('Head')*(1-k)+O('Hair')*k
    if o in('Wings','Spots'):
        a=st(3.35,3.55,z-.15*np.clip(abs(x)-1.4,0,1))[:,None]; l=(x>0)[:,None]; r=st(.0,.25,abs(x)-.08)[:,None]; W=a*np.where(l,O('TopL'),O('TopR'))+(1-a)*np.where(l,O('LowL'),O('LowR')); return O('Chest')*(1-r)+W*r
    if o=='Petals':
        a=st(2.55,2.1,z)[:,None]; b=st(-.3,.3,y)[:,None]; l=st(-.25,.25,x)[:,None]; W=O('Hips')*(1-a)+a*((O('SkirtF')*(1-b)+O('SkirtB')*b)*.7+.3*(O('LegL')*l+O('LegR')*(1-l)))
        s=(x>0)[:,None]; W=np.where((z>3.4)[:,None],np.where(s,O('ClavL'),O('ClavR')),W); W=np.where(((abs(x)>.72)&(z<3.4)&(z>2.4)&(y>-.5)&(abs(x)>.55+.35*(2.6-z).clip(0)))[:,None],np.where(s,O('ForeL'),O('ForeR')),W); return np.where((z<1.98)[:,None]&(abs(x)<.42)[:,None]&(y<.0)[:,None]&(y>-.42)[:,None],np.where(s,O('ShinL'),O('ShinR')),W)
    return near(v)
ANIMS=Q.anims(2.8); SPEED=Q.SPEED; CAM=(4.4,27)
