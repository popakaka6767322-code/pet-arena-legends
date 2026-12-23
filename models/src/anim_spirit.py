# Скелет и движения лесного духа: ног нет, он парит. Плащ, хвост из корней и кружащие листья на своих костях
from rigkit import *
from spirit import *
T_=[tuple(axis(s)) for s in (0,.28,.55,.8,1)]
B={'Hips':(None,(0,.1,2.4),(0,.06,2.75)),'Chest':('Hips',(0,.06,2.75),(0,.02,3.55)),'Neck':('Chest',(0,0,3.55),(0,-.15,4.05)),'Head':('Neck',(0,-.18,4.05),(0,-.2,5.0))}
for i in range(4): B[f'Tail{i+1}']=('Hips' if i==0 else f'Tail{i}',T_[i],T_[i+1])
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.1,.02,3.55),SH),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(1.28,-.52,2.02)),('Fing','Hand',(1.28,-.54,2.0),(1.27,-1.0,1.4))): B[n+q]=(par+(q if par!='Chest' else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
for q,x,y in (('L',.5,.3),('M',0,.5),('R',-.5,.3)): B['Cape'+q+'1']=('Chest',(x*.9,y,3.35),(x*1.15,y+.25,2.45)); B['Cape'+q+'2']=('Cape'+q+'1',(x*1.15,y+.25,2.45),(x*1.35,y+.42,1.3))
for i,(z,r,_) in enumerate(ORB): B[f'Orb{i+1}']=('Hips',(0,.1,z),(0,.1,z+.3))
BONES,SMOOTH,FPS,FALL=B,2,30,('Orb1','Orb2','Orb3')
base=biped(B,[(0,0),(0,0)])
def solve(loc,mv,orb=(0,0)):   # orb: на сколько повернулись кружащие листья и насколько наклонён их круг
    D,mv=base(loc,mv); a,b=orb
    for i in range(3): D[f'Orb{i+1}']=rx(b*(1,-.7,.8)[i])@rz(a*(1,-1,1)[i])
    return D,mv
RAD=dict(Hips=.3,Chest=.45,Neck=.16,Tail=.24,Clav=.18,Arm=.12,Fore=.12,Hand=.13,Fing=.2)
def weights(V,names,H,T):
    W=np.zeros((len(V),len(names)))
    for i,n in enumerate(names):
        r=RAD.get(n) or RAD.get(n[:-1])
        if not r: continue
        w=1/np.maximum(cone(V,H[i],T[i],1e-3,1e-3)/r,.12)**5
        if n[-1] in 'LR': w=w*(V[:,0]*(1 if n[-1]=='L' else -1)>0)
        W[:,i]=w
    return W/W.sum(1,keepdims=True)
def fix(V,W,names):
    p=sym(V); x,y,z=p.T; e=lambda n: one(names,n)[None]; s=np.where(V[:,0]>0,1,0)[:,None]; f=(x>.75)*(z<2.35)
    W=W+(e('Head')-W)*st(3.85,4.08,z)[:,None]; g=e('FingL')*s+e('FingR')*(1-s); h=e('HandL')*s+e('HandR')*(1-s); W=W+(h-W)*(f*(z<2.16))[:,None]
    return W+(g-W)*(f*st(-.5,-.62,y+.25*(x<1.1)*(z>1.7)))[:,None]
def bind(o,v,near,inv,names):
    e=lambda n: one(names,n)[None]; z=v[:,2]; orb=np.concatenate([e('Orb1'),e('Orb2'),e('Orb3')])[np.abs(z[:,None]-A(*[q[0] for q in ORB])).argmin(1)]
    if o in ('Eyes','Mask'): return np.tile(e('Head'),(len(v),1))
    if o=='Loose': return orb
    if o=='Glow': r=np.hypot(v[:,0],v[:,1]-.1); return np.where((z>5)[:,None],e('Head'),np.where((r>.8)[:,None],orb,e('Chest')))
    i=leaves_(v,LV)[2]; c=A(*[q[0] for q in LV])[i]; s=(v[:,0]>0)[:,None]; an=np.degrees(np.arctan2(v[:,0],v[:,1]-.0)); l,r=st(8,62,an)[:,None],st(8,62,-an)[:,None]; k=st(2.75,2.15,z)[:,None]; t=st(3.15,3.6,z)[:,None]
    cape=sum(w*(e('Cape'+q+'1')*(1-k)+e('Cape'+q+'2')*k) for q,w in (('L',l),('R',r),('M',1-l-r)))*(1-t)+e('Chest')*t
    pad=.15*e('Chest')+np.where(s,.6*e('ClavL')+.25*e('ArmL'),.6*e('ClavR')+.25*e('ArmR')); return np.where((i<NCAPE)[:,None],cape,np.where((c[:,2]>3.85)[:,None],e('Head'),pad))
def cape(t,k,up,w,spread=0):   # складки бегут сверху вниз
    o={}
    for q,p,s in (('L',.0,1),('M',.12,0),('R',.24,-1)): o['Cape'+q+'1']=(up+w*S_(t,k,-p),-s*spread,0); o['Cape'+q+'2']=(up*.5+w*1.4*S_(t,k,-p-.2),-s*spread*.4,0)
    return o
def tail(t,k,up,w,side): return {f'Tail{i+1}':(up[i]+w*(1+.3*i)*S_(t,k,-.13*i),side*(1+.35*i)*S_(t,1,-.13*i),0) for i in range(4)}
def fing(l,r=None): return dict(FingL=-l,FingR=-(l if r is None else r))
def idle(t):   # парит, покачивается, будто на ветру
    b=S_(t); c=S_(t,1,-.2)
    return solve(dict(Hips=(3+2*c,2.5*b,4*b),Chest=(3-2*b,-1.5*b,-3*b),Neck=2*c,Head=(-5+3*c,8*b,9*b),**tail(t,1,(2,0,0,0),6,5),**cape(t,1,4,4),**fing(8*b,8*b),**arms((14+6*c,10+5*b,26+8*c,8*b,2*b),(14+6*c,10+5*b,26+8*c,8*b,2*b))),A(.06*b,0,.16*S_(t,2)*.6),(360*t,8*b))
def walk(t):   # плывёт, чуть подавшись вперёд, руки и плащ отстают
    b=S_(t); c=S_(t,2,-.15)
    return solve(dict(Hips=(18+2*c,4*b,5*b),Chest=(8-1.5*c,-2*b,-4*b),Neck=-8,Head=(-20-2*c,4*b,4*b),**tail(t,1,(6,5,4,3),7,7),**cape(t,2,12,5),**fing(10*b),**arms((-6+8*b,16,22+8*b,-10+8*b,2*c),(-6-8*b,16,22-8*b,-10-8*b,2*c))),A(.1*b,0,.09*c),(360*t,10*b))
def run(t):   # летит стрелой: тело вытянуто, хвост и плащ струятся сзади
    b=S_(t); c=S_(t,2,-.1)
    return solve(dict(Hips=(50+3*c,9*b,6*b),Chest=(14-2*c,-3*b,-4*b),Neck=-22,Head=(-38-2*c,-5*b,3*b),**tail(t,1,(6,2,-2,-4),9,9),**cape(t,2,14,8,6),**fing(-14+8*c),**arms((-34+6*c,22+4*b,-10+6*c,-22,0),(-34+6*c,22-4*b,-10+6*c,-22,0))),A(.16*b,.35,-.25+.1*c),(360*t,16*b))
def gust(t):   # собрал ветер у сердца, закружился и выбросил его руками вперёд
    k=lambda *v: key(t,(0,.2,.5,.62,.78,1),v); w=S_(t,5)*st(0,.2,t)*st(1,.8,t); I=idle(0); f=st(.18,.6,t)*360-26*st(0,.2,t)*st(.42,.2,t); a=lambda s: arms((k(12.9,70,30,136,128,12.9),k(10,-12,78,8,10,10),k(21,92,-20,-34,-28,21),k(0,40,-20,26,18,0),k(0,-4,8,6,4,0)))
    return solve(dict(Hips=(k(1,8,-6,24,18,1),0,f),Chest=(k(3,10,-10,16,12,3),0,0),Neck=k(-1.9,8,-6,-8,-6,-1.9),Head=(k(-7.9,10,-6,-30,-24,-7.9),0,0),**tail(t,2,(k(-0,10,-14,30,18,0),k(0,8,-10,14,8,0),k(0,8,-8,8,4,0),0),6*st(0,.2,t)*st(1,.8,t),0),**cape(t,4,k(0,0,34,-8,20,0),6*st(0,.2,t)*st(1,.8,t),k(0,0,16,0,0,0)),**fing(k(0,34,-20,16,8,0)),**a(0)),
        A(0,k(0,.35,0,-.95,-.75,0),k(0,-.35,.6,.1,.0,0)),(1080*st(0,1,t),k(0,-10,0,0,0,0)))
def hit(t):   # порывом отнесло назад, плащ накрыло вперёд
    k=lambda *v: key(t,(0,.22,.5,1),v)
    return solve(dict(Hips=(k(1,-24,-8,1),0,k(0,20,6,0)),Chest=(k(3,-14,-2,3),k(0,-8,-3,0),k(0,12,4,0)),Neck=k(-1.9,-12,2,-1.9),Head=(k(-7.9,-26,4,-7.9),k(0,-20,10,0),k(0,14,-6,0)),**tail(t,2,(k(0,-26,-8,0),k(0,-18,-4,0),k(0,-14,4,0),k(0,-12,6,0)),0,0),**cape(t,2,k(0,-14,10,0),0,k(0,14,4,0)),**fing(k(0,-30,-8,0)),
        **arms((k(12.9,56,28,12.9),k(10,56,26,10),k(21,40,40,21),k(0,-20,0,0),k(0,10,3,0)),(k(12.9,-14,6,12.9),k(10,60,28,10),k(21,16,30,21),k(0,-20,0,0),k(0,10,3,0)))),A(0,k(0,.75,.45,0),k(0,.2,-.1,0)),(k(0,60,200,360),k(0,26,-10,0)))
def faint(t):   # взмыл, сердце надорвалось, осел на землю и увял
    k=lambda *v: key(t,(0,.18,.42,.58,.76,1),v)
    D,mv=solve(dict(Hips=(k(1,-14,10,30,24,25),0,k(0,10,4,0,0,0)),Chest=(k(3,-18,12,40,33,35),k(0,6,2,0,0,0),0),Neck=k(-1.9,-14,10,8,12,12),Head=(k(-7.9,-24,8,-2,8,8),k(0,14,-8,10,13,13),k(0,0,0,8,10,10)),**{f'Tail{i+1}':(k(0,*v),k(0,0,8,j,j,j),0) for i,(v,j) in enumerate((((-10,20,60,58,58),0),((-8,14,-4,-6,-6),8),((-6,10,-14,-16,-16),14),((-6,8,-8,-10,-10),16)))},
        **{'Cape'+q+'1':(k(0,-4,30,-6,2,0),s*k(0,8,10,-4,-6,-6),0) for q,s in (('L',-1),('M',0),('R',1))},**fing(k(0,-30,-10,0,-8,-8)),
        **arms((k(12.9,96,120,108,103,103),k(10,50,50,16,18,18),k(21,40,20,-10,-14,-14),k(0,-10,-20,20,20,20),0),(k(12.9,110,104,103,97,97),k(10,56,50,22,24,24),k(21,40,20,-14,-18,-18),k(0,-10,-20,20,20,20),0))),
        A(0,k(0,.1,.05,0,0,0),k(0,.35,-.7,-2.02,-1.92,-1.97)),(k(0,120,260,330,350,360),k(0,12,-5,0,0,0)))
    f=st(.36,.8,t); H=A(*B['Hips'][1]); return D,mv,{f'Orb{i+1}':A(0,0,.22-(H+mv+D['Hips']@(A(0,.1,ORB[i][0])-H))[2])*f**1.5 for i in range(3)}   # листья опадают
def soft(f,back):   # разовое движение плавно начинается из стойки и возвращается в неё
    I=idle(0)
    def g(t):
        D,mv,*r=f(t); w=max(st(.12,0,t),st(.86,1,t)*back)
        if w: D={n:(lambda q:q[0]@q[2])(np.linalg.svd(D[n]*(1-w)+I[0][n]*w)) for n in D}; mv=mv*(1-w)+I[1]*w
        return D,mv,*r
    return g
ANIMS={'Idle':(3.0,idle),'Walk':(1.6,walk),'Run':(.8,run),'Attack':(1.4,soft(gust,1)),'Hit':(.5,soft(hit,1)),'Faint':(1.6,soft(faint,0))}; SPEED={'Walk':4,'Run':14}; CAM=(3.3,27)
