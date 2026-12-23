# Скелет и движения болотного шамана: ходит вперевалку с посохом, бежит прыжками, горло раздувается
from rigkit import *
from toad import SH,EL,WR,HA,ST,LA
B={'Hips':(None,(0,.1,1.4),(0,.1,1.9)),'Spine':('Hips',(0,.1,1.9),(0,.05,2.4)),'Chest':('Spine',(0,.05,2.4),(0,-.05,2.95)),'Head':('Chest',(0,-.05,3.0),(0,-.5,4.1)),'Throat':('Head',(0,-.7,3.0),(0,-1.25,2.95)),'Reeds':('Chest',(0,.8,2.95),(0,1.25,1.9))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.45,.0,2.75),(.95,-.05,2.9)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(1.62,-.95,1.3)),('Leg','Hips',(.62,.12,1.35),(1.02,-.42,1.05)),('Shin','Leg',(1.02,-.42,1.05),(.86,.15,.42)),('Foot','Shin',(.86,.15,.42),(.9,-.85,.1))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
B['Staff']=('HandR',tuple(ST),tuple(ST+A(0,0,1.))); B['Lamp']=('Staff',tuple(LA+A(0,0,.5)),tuple(LA))
BONES,SMOOTH,FPS,FALL=B,6,30,('Throat',)
RAD=dict(Hips=1.1,Spine=1.05,Chest=.95,Head=1.05,Throat=.42,Clav=.4,Arm=.36,Fore=.28,Hand=.24,Leg=.55,Shin=.4,Foot=.35)
class To(Bip):
    def extra(s,kind,t,h):
        tr,hd,back,w=s.trail(kind,t,h); d={'idle':0,'walk':4+5*S_(t),'run':34}.get(kind,0)
        d={'attack':key(t,(0,.32,.46,.56,.72,1),(0,-46,20,72,60,0)),'cast':key(t,(0,.32,.46,.74,1),(0,-14,26,22,0)),'buff':key(t,(0,.3,.72,1),(0,-6,-6,0)),'ult':key(t,(0,.2,.42,.52,.58,.76,1),(0,10,-50,30,76,70,0)),'faint':-82*st(.2,.6,t)}.get(kind,d)
        L=s.held(h,'R',d); return dict(Staff=L,Lamp=(-d+3*w(.1)+(10*S_(t*3)*sin(np.pi*t) if kind in('attack','ult','cast') else 0),0,2.5*w(.3)),Reeds=(-.5*tr+.35*back+w(0)-8*(kind=='faint')*st(.3,.55,t),0,.5*w(.2)))
    def pose(s,kind,t,*a,**k):
        D,m=Bip.pose(s,kind,t,*a,**k)[:2]; p={'idle':.5-.5*cos(4*np.pi*t),'walk':.3,'buff':st(.15,.35,t)*st(1,.75,t)*(1+.2*S_(t*7)),'cast':st(0,.32,t)*st(.5,.4,t)*1.2}.get(kind,0); return D,m,{'Throat':D['Head']@A(0,-.17,-.04)*p}
    def run(s,t):   # прыжками: обе лапы толкаются вместе
        o=s.o; D=o['RD']; q=np.clip((t%1-D)/(1-D),0,1); air=sin(np.pi*q); c=1-st(0,.6,np.clip(t/D,0,1)) if t<D else 0; g=sin(np.pi*np.clip(t/D,0,1)); f=step(t,o['RS'],D,o['rlift'],.05,30); f=(f[0],f[1]+air*.75,f[2]+30*air*(1-2*q))
        return s.pose('run',t,dict(Hips=16+8*g-22*sin(2*np.pi*q)*(q>0)*.6,Spine=4+4*g,Chest=2,Head=-14-6*g+10*air),s.arm(s.al,30*air-20,26*air,10),s.arm(s.ar,16,8,20),(0,-.1,.95*air-.28*g),{'L':f,'R':f})
Q=To(B,[(-1.1,-.38),(.12,-.38)],RAD,pose=dict(Hips=0,Spine=0,Chest=0,Head=0),al=(4,8,10,0,0),ar=(0,0,0,0,0),T=1.1,S=.95,D=.62,lift=.3,RT=.72,RS=2.2,RD=.34,rlift=.15,drop=.05,swing=16,lie=1.05,fist=.3,tip=.2,hop=1.6,at=(1.1,1.2,1.3,1.6))
def walk(t):
    w=S_(t,1,-.05); c=cos(2*np.pi*t); o=Q.o; f=lambda p: step(p,o['S'],o['D'],o['lift'],0,10)
    return Q.pose('walk',t,dict(Hips=(3,7*w,7*c),Spine=(0,-3*w,-6*c),Chest=(2*S_(t,2),-3*w,-5*c),Head=(0,-3*w,4*c)),Q.arm(Q.al,-18*c,4),Q.arm(Q.ar,10*c+4,2,12+8*c),(.16*w,0,-.03+.05*S_(t,2,-.15)),{'L':f(t),'R':f(t+.5)})
Q.walk=walk; solve=Q.base; weights=Q.weights
def fix(V,W,names):
    k=st(3.35,3.7,V[:,2])[:,None]; W=W*(1-k)+one(names,'Head')*k; k=st(.5,.3,V[:,2])[:,None]; W=W*(1-k)+np.where((V[:,0]>0)[:,None],one(names,'FootL'),one(names,'FootR'))*k; return W/W.sum(1,keepdims=True)
def bind(o,v,near,inv,names):
    n=len(v); z=v[:,2]; O=lambda q: one(names,q)
    if o in('Eyes','Lily','Flower','Pistil'): return np.tile(O('Head'),(n,1))
    if o in('Staff','Lamp','Flame'): return np.tile(O('Staff' if o=='Staff' else 'Lamp'),(n,1))
    if o=='Bones': return np.tile(O('Chest'),(n,1))
    if o=='Rope': return np.where((v[:,0]>1.25)[:,None],O('ForeL'),O('Chest'))
    k=st(2.95,2.1,z)[:,None]; return O('Chest')*(1-k)+O('Reeds')*k
ANIMS=Q.anims(3.0); SPEED=Q.SPEED; CAM=(2.6,23)
