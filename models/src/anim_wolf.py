# Скелет и движения пепельного волка. Углы в градусах вокруг оси X: плюс опускает морду.
from sdf import *
from wolf import PV,HS,FL,hd
FPS=30; SMOOTH=6; RIGID=('Bone','Eyes','Shards')
def up(*q): return tuple((A(*q)-PV)*HS+PV)
BONES={'Hips':(None,(0,1.75,2.85),(0,.8,2.88)),'Spine':('Hips',(0,.8,2.88),(0,-.35,2.95)),'Chest':('Spine',(0,-.35,2.95),(0,-1.15,3.3)),
 'Neck':('Chest',(0,-1.15,3.3),(0,-1.95,4.0)),'Head':('Neck',(0,-1.95,4.0),up(0,-3.6,4.1)),'Jaw':('Head',up(0,-2.35,3.83),up(0,-3.4,3.58)),
 'Tail1':('Hips',(0,2.3,2.9),(0,2.85,2.7)),'Tail2':('Tail1',(0,2.85,2.7),(0,3.4,2.7)),'Tail3':('Tail2',(0,3.4,2.7),(0,4.6,3.1))}
LEG={}
for s,x in (('L',1),('R',-1)):
    BONES['Ear'+s]=('Head',up(.38*x,-2.05,4.5),up(.72*x,-1.62,5.25))
    for k,par,J in (('F','Chest',[(.62,-.85,2.85),(.76,-.42,1.85),(.76,-.74,.95),(.74,-.9,.3),(.74,-1.6,.12)]),('B','Hips',[(.52,1.55,2.75),(.74,1.1,1.8),(.72,2.1,1.08),(.73,1.92,.3),(.73,1.2,.12)])):
        J=[(q[0]*x,q[1],q[2]) for q in J]; LEG[k+s]=J
        for i,n in enumerate(('Up','Low','Foot','Paw')): BONES[k+n+s]=(par if i==0 else k+('Up','Low','Foot')[i-1]+s,J[i],J[i+1])
RAD=dict(Hips=.75,Spine=.72,Chest=.9,Neck=.62,Head=.6,Jaw=.2,Tail1=.3,Tail2=.32,Tail3=.3,EarL=.2,EarR=.2,FUp=.5,FLow=.34,FFoot=.27,FPaw=.27,BUp=.55,BLow=.36,BFoot=.25,BPaw=.26)
def weights(V,names,H,T):
    W=np.zeros((len(V),len(names)))
    for i,n in enumerate(names):
        r=RAD.get(n) or RAD[n[:-1]]; d=cone(V,H[i],T[i],1e-3,1e-3)/r; w=1/np.maximum(d,.12)**5
        if n[-1] in 'LR' and n!='Tail': w=w*st(-.05,.12,V[:,0]*(1 if n[-1]=='L' else -1))
        if n=='Jaw' or n.startswith('Ear'): w=w*0
        if n[1:4]=='Up'+n[-1]: w=w*st(3.35,2.5,V[:,2])*st(.1,.5,np.abs(V[:,0]))   # лопатка и бедро не тянут спину и живот
        if n[0]=='F' and n[-1] in 'LR': w=w*np.where(V[:,2]>1.35,st(.35,-.05,V[:,1]),1)
        if n[0]=='B' and n[-1] in 'LR': w=w*np.where(V[:,2]>1.35,st(.45,.85,V[:,1]),1)
        W[:,i]=w
    return W/W.sum(1,keepdims=True)
def fix(V,W,names):
    """Пасть и уши: граница точная, сглаживать её нельзя."""
    p=hd(sym(V)); h,j=names.index('Head'),names.index('Jaw'); q=(p-A(0,-2.62,3.86))[:,1]; mz=3.86+.06*(q/1.48)*1.+.5*np.clip(-q/1.48,0,1)**2*0
    lo=(p[:,2]<np.interp(p[:,1],[-3.6,-3.2,-2.9,-2.6],[3.77,3.8,3.83,3.86])); m=st(-2.35,-2.62,p[:,1])*lo*(p[:,2]>3.2)*(V[:,2]>3.0)
    W=W*(1-m)[:,None]; W[:,j]+=m
    for s,x in (('L',1),('R',-1)): i=names.index('Ear'+s); m=st(4.5,4.8,p[:,2])*(V[:,0]*x>0)*(blade(p,(.36,-2.05,4.45),(.72,-1.62,5.25),.33,.15,(.35,-1,.1))<.05); W=W*(1-m)[:,None]; W[:,i]+=m
    return W
def anchor(o,v):   # язык пламени на спине целиком держится за своё основание, иначе его мнут уши
    if o!='Flames': return v
    p=sym(v); D=np.stack([blade(p,*it) for it in FL]); a=np.stack([it[0] for it in FL])[D.argmin(0)]; a[:,0]=np.sign(v[:,0])*np.abs(a[:,0]); return np.where((v[:,1]>2.4)[:,None],v,a)
def soft(o,w,names):
    if o=='Flames': w=w*np.array([n[-1] not in 'LR' for n in names]); assert w.sum(1).min()>.05; w=w/w.sum(1,keepdims=True)
    return w
def rigid(o,v,w,names):
    r=np.zeros(len(names)); c=v.mean(0); p=hd(sym(c[None]))[0]
    if c[2]>3 and o!='Shards':   # глаза и верхние зубы на черепе, нижние на челюсти
        r[names.index('Jaw' if o=='Bone' and np.linalg.norm(p-A(.135,-3.27,3.76))<.09 or np.linalg.norm(p-A(.225,-3.06,3.76))<.07 else 'Head')]=1; return r
    if o=='Bone': r[names.index('FBPaw'[0 if c[1]<.4 else 1]+'Paw'+('L' if c[0]>0 else 'R'))]=1; return r
    return w.mean(0)
def rx(d): d=radians(d); return np.array([[1,0,0],[0,cos(d),-sin(d)],[0,sin(d),cos(d)]])
def rz(d): d=radians(d); return np.array([[cos(d),-sin(d),0],[sin(d),cos(d),0],[0,0,1]])
def ry(d): d=radians(d); return np.array([[cos(d),0,sin(d)],[0,1,0],[-sin(d),0,cos(d)]])
def ang(v): return np.arctan2(v[2],v[1])
def solve(loc,mv,feet):
    """loc: поворот кости относительно родителя, feet: сдвиг стопы (y,z), наклон плюсны и лапы. Ноги считаем так, чтобы лапа стояла где надо."""
    D={}; P={}
    for n,(par,h,t) in BONES.items():
        if n in D: continue            # ниже плеча и бедра уже посчитано
        L=loc.get(n,np.eye(3)); D[n]=(D[par] if par else np.eye(3))@L; P[n]=P[par]+D[par]@(A(*h)-A(*BONES[par][1])) if par else A(*h)+mv
        if n[1:3]=='Up':
            k=n[0]; s=n[-1]; J=[A(*q) for q in LEG[k+s]]; dy,dz,foot,paw=feet.get(k+s,(0,0,0,0)); dz=max(dz,.85*sin(radians(max(0,paw))))   # на носке пятка поднята ровно настолько, чтобы когти не ушли в землю
            an=J[3]+A(0,dy,dz); wr=an+rx(foot)@(J[2]-J[3]); hip=P[n]; v=wr-hip; v[0]=0; l1,l2=[np.linalg.norm((J[i+1]-J[i])[1:]) for i in (0,1)]
            L=np.linalg.norm(v); L2=min(L,(l1+l2)*.998); b=np.arccos(np.clip((l1*l1+L2*L2-l2*l2)/(2*l1*L2),-1,1)); u=ang(v)+(b if k=='F' else -b)
            kn=hip+A(0,cos(u),sin(u))*l1; g=ang(wr-kn); g0=ang(J[2]-J[1]); u0=ang(J[1]-J[0])
            U=rx(np.degrees(u-u0)); G=rx(np.degrees(g-g0)); F=rx(foot); Q=rx(paw); FK[k+s]=max(0,L-(l1+l2)*.998)
            D[k+'Up'+s],D[k+'Low'+s],D[k+'Foot'+s],D[k+'Paw'+s]=U,G,F,Q
            for a,b_,c in (('Low','Up',0),('Foot','Low',1),('Paw','Foot',2)): P[k+a+s]=P[k+b_+s]+D[k+b_+s]@(J[c+1]-J[c])
    return D,mv
FK={}
S_=lambda t,k=1,p=0: sin(2*np.pi*(k*t+p))
def idle(t):
    b=S_(t); loc=dict(Hips=rx(.4*b),Spine=rx(-.8*b),Chest=rx(-1.2*b),Neck=rx(2.2*S_(t,1,-.12)),Head=rx(-1.5*S_(t,1,-.2))@rz(3*S_(t,1,.3)),Jaw=rx(3+3*S_(t,2)),
      Tail1=rz(6*S_(t))@rx(2*b),Tail2=rz(9*S_(t,1,-.12)),Tail3=rz(12*S_(t,1,-.25)),EarL=rx(-4*max(0,S_(t,2,.1))**3),EarR=rx(-6*max(0,S_(t,2,.55))**3))
    return solve(loc,A(.03*S_(t,1,.2),0,.045*b),{})
STRIDE,DUTY,WALK=1.5,.62,1.0
def step(ph,k):
    ph%=1
    if ph<DUTY: q=ph/DUTY; return (-STRIDE/2+STRIDE*q,.0+.1*st(.8,1,q),(16 if k=='F' else 14)*st(.7,1,q)*1.,(20*st(.75,1,q)))
    q=(ph-DUTY)/(1-DUTY); e=q*q*(3-2*q); lift=sin(np.pi*q)**.9
    return (STRIDE/2-STRIDE*e,.1*(1-q)+(.42 if k=='F' else .34)*lift,(16 if k=='F' else 14)*(1-q)+(55 if k=='F' else 30)*lift*(1-.35*q),20*(1-q)**2+(38 if k=='F' else 25)*lift*(1-q*1.2))
def walk(t):
    feet={k+s:step(t+p,k) for k,s,p in (('B','L',0),('F','L',.75),('B','R',.5),('F','R',.25))}
    loc=dict(Hips=ry(2.5*S_(t,1,.1))@rz(3*S_(t,1,.25)),Spine=rz(-3*S_(t,1,.25)),Chest=rz(-3*S_(t,1,.2))@ry(-3*S_(t,1,.1))@rx(1.2*S_(t,2,.1)),Neck=rx(4+2.5*S_(t,2,.2))@rz(2*S_(t,1,.2)),Head=rx(-3-2*S_(t,2,.1))@rz(1.5*S_(t,1,.2)),Jaw=rx(4+3*S_(t,2)),
      Tail1=rz(7*S_(t,1,.1))@rx(-4),Tail2=rz(9*S_(t,1,-.05)),Tail3=rz(12*S_(t,1,-.18)),EarL=rx(4*S_(t,2)),EarR=rx(4*S_(t,2)))
    return solve(loc,A(.05*S_(t,1,.3),0,-.1+.05*S_(t,2,.05)),feet)
RSTRIDE,RDUTY,RUN=2.0,.25,.5
def gallop(ph,k,mid):   # лапа толкается четверть цикла, остальное время летит вперёд поджатой
    ph%=1; f=k=='F'
    if ph<RDUTY: q=ph/RDUTY; return (mid-RSTRIDE/2+RSTRIDE*q,0,24*st(.55,1,q),24*st(.6,1,q))
    q=(ph-RDUTY)/(1-RDUTY); e=st(.0,.94,q); l=sin(np.pi*min(1,q*1.04)**.8)
    return (mid+RSTRIDE/2-RSTRIDE*e-.25*l*(q>.5)*st(.5,.8,q),(.95 if f else .8)*l,24*(1-q)**2+(75 if f else 38)*l*(1-.55*q),24*(1-q)**2+(55 if f else 34)*l*(1-1.25*q))
def run(t):
    c=lambda p: cos(2*np.pi*(t-p)); fx=c(.93); up=c(.12)          # fx: спина сжата (1) или вытянута (-1), up: перед выше зада
    feet={'BL':gallop(t,'B',-.12),'BR':gallop(t-.1,'B',-.12),'FL':gallop(t-.45,'F',-.15),'FR':gallop(t-.56,'F',-.15)}
    loc=dict(Hips=rx(1-11*fx-6*up),Spine=rx(1+15*fx),Chest=rx(6*fx),Neck=rx(19-7*fx+4*up),Head=rx(-17-1*fx+2*up),Jaw=rx(9+5*c(.3)),
      Tail1=rx(-8+9*c(.2)),Tail2=rx(-6+10*c(.32))@rz(4*S_(t)),Tail3=rx(-2+12*c(.44))@rz(6*S_(t,1,-.1)),EarL=rx(-20-6*c(.25)),EarR=rx(-20-6*c(.3)))
    return solve(loc,A(0,.1*c(.5),-.17+.19*c(.88)),feet)
def key(t,*ks):   # плавно между ключами (время, значение)
    T,V=zip(*ks); i=max(0,min(len(T)-2,int(np.searchsorted(T,t,side='right'))-1)); q=np.clip((t-T[i])/(T[i+1]-T[i]),0,1); return V[i]+(V[i+1]-V[i])*q*q*(3-2*q)
def bite(t):
    k=lambda *v: key(t,*zip((0,.27,.42,.5,.6,1),v)) # покой, замах, бросок, укус, удержание, покой
    y=k(0,.55,-1.0,-1.15,-1.0,0); z=k(0,-.42,-.2,-.25,-.25,0); ff=k(0,0,-.95,-1.0,-.95,0); lift=.5*max(0,sin(np.pi*np.clip((t-.27)/.15,0,1)))+.25*max(0,sin(np.pi*np.clip((t-.62)/.36,0,1)))
    sh=k(0,0,0,1,.0,0)*0+(S_(t*7) *6*st(.5,.54,t)*st(.74,.62,t))
    loc=dict(Hips=rx(k(0,4,-5,-4,-3,0)),Spine=rx(k(0,3,-4,-3,-2,0)),Chest=rx(k(0,5,-6,0,0,0)),Neck=rx(k(0,-16,14,24,20,0))@rz(sh),Head=rx(k(0,-4,-26,-6,-6,0))@rz(sh)@ry(sh*.8),Jaw=rx(k(0,10,34,-9,-7,0)),
      Tail1=rx(k(0,14,-14,-10,-6,0)),Tail2=rx(k(0,8,-12,-8,-4,0))@rz(8*S_(t,2)*(1-t)*t*4),Tail3=rx(k(0,8,-14,6,2,0)),EarL=rx(k(0,-28,-34,-30,-24,0)),EarR=rx(k(0,-28,-34,-30,-24,0)))
    fl=k(0,0,18,0,0,0); return solve(loc,A(0,y,z),{'FL':(ff,lift,fl+lift*50,lift*40),'FR':(ff*.8,lift*.8,fl+lift*45,lift*36),'BL':(0,.12*k(0,0,1,1,.9,0),k(0,0,22,24,20,0),0*t+k(0,0,16,18,15,0)),'BR':(0,.12*k(0,0,1,1,.9,0),k(0,0,22,24,20,0),k(0,0,16,18,15,0))})
ANIMS={'Idle':(2.4,idle),'Walk':(WALK,walk),'Run':(RUN,run),'Bite':(1.1,bite)}
SPEED={'Walk':STRIDE/(DUTY*WALK),'Run':RSTRIDE/(RDUTY*RUN)}   # стады в секунду
