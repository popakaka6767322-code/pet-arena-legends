# Скелет и движения Мороза-воеводы: идёт степенно, опираясь на посох, бежит скользя по льду, бурю призывает ударом посоха о землю
from rigkit import *
from frost import SH,EL,WR,LG,ST,HC
B={'Hips':(None,(0,.06,2.7),(0,.05,3.1)),'Spine':('Hips',(0,.05,3.1),(0,.04,3.7)),'Chest':('Spine',(0,.04,3.7),(0,.04,4.6)),'Neck':('Chest',(0,.04,4.65),(0,-.15,5.0)),'Head':('Neck',(0,-.15,5.0),(0,-.25,6.2)),
 'Beard1':('Head',(0,-.72,4.85),(0,-.95,4.0)),'Beard2':('Beard1',(0,-.95,4.0),(0,-1.0,2.95)),'SkirtF':('Hips',(0,-.55,2.7),(0,-.95,.8)),'SkirtB':('Hips',(0,.62,2.7),(0,1.0,.8))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.2,.05,4.4),(.86,.05,4.5)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(1.46,-.66,2.5)),('Leg','Hips',LG[0],LG[1]),('Shin','Leg',LG[1],LG[2]),('Foot','Shin',LG[2],(.49,-.6,.14))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
B['Staff']=('HandR',tuple(ST),tuple(ST+A(0,0,1)))
BONES,SMOOTH,FPS=B,4,30
RAD=dict(Hips=.6,Spine=.6,Chest=.75,Neck=.36,Head=.55,Clav=.42,Arm=.36,Fore=.3,Hand=.25,Leg=.38,Shin=.3,Foot=.26)
class Fr(Bip):
    def extra(s,kind,t,h):
        tr,hd,back,w=s.trail(kind,t,h); c=kind in('idle','walk','run'); f=st(.3,.62,t) if kind=='faint' else 0; k=lambda T,*v: key(t,T,v)
        d={'idle':0,'walk':3-7*cos(2*np.pi*(t-.03)),'run':48,'attack':k((0,.32,.46,.56,.72,1),0,-50,26,78,68,0),'cast':k((0,.32,.46,.74,1),0,-16,36,32,0),'buff':k((0,.3,.72,1),0,-5,-5,0),'ult':k((0,.2,.42,.52,.58,.76,1),0,8,-12,0,2,2,0),'faint':-80*st(.2,.6,t),'hit':-10*sin(np.pi*t)}[kind]
        b=-.75*(tr+hd)+.35*back; r=dict(Staff=s.held(h,'R',d),Beard1=(b+w(0)-14*f,0,.5*w(.3)),Beard2=(.25*back+1.3*w(.15)-6*f,0,.7*w(.5)))
        r['SkirtF']=(-.45*tr+{'walk':-3,'run':10}.get(kind,0)+w(0)-8*f,0,.4*w(.2)); r['SkirtB']=(-.45*tr+{'walk':5,'run':20}.get(kind,0)+{'cast':8,'ult':14}.get(kind,0)*sin(np.pi*t)**2+w(.1)-12*f,0,.4*w(.3)); return r
    def run(s,t):   # на коньках без коньков: толчок одной ногой, долгий накат на другой
        w=S_(t); c=cos(2*np.pi*t); u=s.u
        def foot(p): v=S_(p); push=max(0,v); return (u*(1.05*push-.24),u*.3*push**2,58*push)
        return s.pose('run',t,dict(Hips=(24+4*c*c,-9*w,-12*w),Spine=(6,4*w,6*w),Chest=(4+2*c*c,4*w,8*w),Neck=(-6,0,0),Head=(-24,-2*w,-4*w)),s.arm(s.al,-34*w-6,20+8*w,20),s.arm(s.ar,20,10,22),(-.24*u*w,.06*u,-.16*u-.05*u*abs(w)),{'L':foot(t),'R':foot(t+.5)},J=0)
    def ult(s,t):   # поднял посох, ударил им о землю и держит бурю
        T=(0,.24,.44,.5,.56,.8,1); k=lambda *v: key(t,T,v); al,ar=(*s.al,0)[:5],(*s.ar,0)[:5]; z=S_(t*11)*st(.52,.56,t)*st(.86,.68,t)
        return s.pose('ult',t,dict(Hips=(k(0,-6,-9,8,12,9,0),0,k(0,-6,-8,4,5,4,0)),Spine=k(0,-6,-9,8,10,7,0),Chest=(k(0,-8,-13,9,12,6,0),1.5*z,0),Neck=k(0,-4,-6,-4,-6,-6,0),Head=(k(0,-10,-16,-8,-14,-16,0),0,2*z)),
            (k(al[0],40,60,30,40,58,al[0])+3*z,k(al[1],50,84,50,64,78,al[1]),k(al[2],46,36,20,26,30,al[2]),al[3],k(0,4,12,0,4,10,0)),(k(ar[0],60,128,52,34,34,ar[0])+z,k(ar[1],10,8,2,2,2,ar[1]),k(ar[2],40,40,30,30,32,ar[2]),ar[3],k(0,4,14,0,-2,0,0)),
            (0,s.u*k(0,.06,.08,-.1,-.12,-.1,0),s.u*k(0,-.04,.03,-.14,-.2,-.14,0)+.02*z),s.feet(t,k(0,0,0,-.2,-.24,-.24,0),k(0,.08,.12,.12,.12,.12,0),[(.36,.52,.3),(.84,.99,.1)],[(.08,.2,.05),(.86,1,.06)]))
Q=Fr(B,[(-.64,-.2),(.26,-.2)],RAD,pose=dict(Hips=2,Spine=1,Chest=1,Neck=0,Head=-2),al=(6,14,20,0,0),ar=(10,6,12,0,0),T=1.3,S=1.25,D=.63,lift=.26,RT=1.3,RS=2.6,RD=.4,rlift=.4,drop=.05,swing=16,rswing=30,lean=14,heavy=.5,lie=1.0,fist=.25,tip=.2,at=(1.2,1.25,1.3,1.9))
solve=Q.base; ARMS=('Clav','Arm','Fore','Hand')
def weights(V,names,H,T): return Q.weights(V,names,H,T)
def fix(V,W,names):
    k=st(4.8,5.05,V[:,2]-.25*(V[:,1]+.3))[:,None]*(np.abs(V[:,:1])<.8); W=W*(1-k)+one(names,'Head')*k; f=st(.6,.36,V[:,2])[:,None]*(np.abs(V[:,:1])<1.); W=W*(1-f)+np.where(V[:,:1]>0,one(names,'FootL'),one(names,'FootR'))*f; return W/W.sum(1,keepdims=True)
def bind(o,v,near,inv,names):
    n=len(v); x,y,z=v.T; ax=np.abs(x); O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1)); L=lambda q: np.where((x>0)[:,None],O(q+'L'),O(q+'R'))
    onstaff=np.hypot(x-ST[0],y-ST[1])<.26
    def skirt():
        a=st(2.75,2.2,z)[:,None]; b=st(-.35,.35,y)[:,None]; l=st(-.3,.3,x)[:,None]; return O('Hips')*(1-a)+a*(.62*(O('SkirtF')*(1-b)+O('SkirtB')*b)+.38*(O('LegL')*l+O('LegR')*(1-l)))
    if o=='Staff': return T_('Staff')
    if o in('Hat','Eyes'): return T_('Head')
    if o=='Beard':
        a=st(4.95,4.4,z)[:,None]; b=st(4.2,3.4,z)[:,None]; r=O('Head')*(1-a)+a*(O('Beard1')*(1-b)+O('Beard2')*b); h=st(5.3,4.7,z)[:,None]*.6; return np.where((y>-.25)[:,None],O('Head')*(1-h)+O('Chest')*h,r)
    if o=='Gems': return islands(v,inv,lambda q,i: O('Staff' if q[:,0].mean()<-1 else 'Hips' if q[:,2].mean()<3.4 else 'Chest'))
    if o=='Gold': return np.where(onstaff[:,None],O('Staff'),np.where((z<3.4)[:,None],O('Hips'),O('Chest')))
    if o=='Ice': return islands(v,inv,lambda q,i: O('Staff') if q[:,0].mean()<-1.25 and q[:,2].max()>6 else O('Head') if q[:,2].mean()>5.72 else O('Chest')*.45+O('Clav'+('L' if q[:,0].mean()>0 else 'R'))*.55)
    if o=='Fur':
        c=st(.6,1.2,ax)[:,None]*.55; r=np.where((z>4.0)[:,None],O('Chest')*(1-c)+L('Clav')*c,np.where((z>2.75)[:,None],O('Spine'),skirt())); r=np.where((np.linalg.norm(np.stack([ax-1.4,y+.12,z-3.08],1),axis=1)<.66)[:,None],L('Fore'),r); return np.where(((z>5.3)&(ax<.85))[:,None],O('Head'),r)
    if o=='Coat':
        w=near(v); a=np.array([q[:-1] in ARMS for q in names]); w=np.where(((ax<.8)&(z<4.05))[:,None],w*~a,w); w=np.where(((ax>1.02)&(z<3.75))[:,None],w*a,w)+1e-9; w=w/w.sum(1,keepdims=True); k=st(2.95,2.6,z)[:,None]*(ax<1.0+(z<2.4)*9)[:,None]; return w*(1-k)+skirt()*k
    return near(v)
ANIMS=Q.anims(3.2); SPEED=Q.SPEED; SPEED['Run']=14.; CAM=(3.6,29)
