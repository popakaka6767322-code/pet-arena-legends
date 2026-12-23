# Скелет и движения гоблина: крадётся на полусогнутых, бежит пригнувшись, бьёт в прыжке, а поверженный падает на спину
from rigkit import *
from goblin import *
B={'Hips':(None,(0,.15,1.5),(0,.14,1.8)),'Spine':('Hips',(0,.14,1.8),(0,.05,2.2)),'Chest':('Spine',(0,.05,2.2),(0,0,2.85)),'Neck':('Chest',(0,-.12,2.85),(0,-.45,3.1)),'Head':('Neck',(0,-.45,3.1),(0,-.55,3.9)),'Jaw':('Head',(0,-.58,3.08),(0,-1.15,2.95)),
   'FlapF':('Hips',(0,-.26,1.62),(0,-.42,.7)),'FlapB':('Hips',(0,.44,1.62),(0,.6,.6)),'Tail':('Chest',(0,.25,3.0),(.15,1.1,2.15)),'Lamp':('Hips',(.55,.08,1.7),(.68,.02,1.1))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Ear','Head',(.4,-.5,3.38),(1.45,-.17,3.75)),('Clav','Chest',(.12,-.03,2.75),(.58,-.05,2.73)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,tuple(A(*HA)+F*.3)),('Leg','Hips',(.28,.15,1.45),(.42,-.24,.96)),('Shin','Leg',(.42,-.24,.96),(.42,.12,.3)),('Foot','Shin',(.42,.12,.3),(.47,-.6,.12))):
        B[n+q]=(par+(q if par in ('Clav','Arm','Fore','Leg','Shin') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
B['Blade']=('HandR',tuple(HR),tuple(HR+UR*1.6))
BONES,SMOOTH,FPS=B,3,30
TO=np.stack([unit(A(-.55,.83,0)),unit(A(.83,.55,0)),A(0,0,-1)],1); FR0=np.stack([UR,BW,BN],1); TO=TO*A(1,1,np.linalg.det(TO)*np.linalg.det(FR0)); FLAT=TO@FR0.T
base=biped(B,[(-1.0,-.28),(.27,-.3)])
def solve(loc,mv,feet={}):   # повязка отходит от бёдер, фонарь всегда висит отвесно
    D,mv=base(loc,mv,feet); a=lambda n: np.degrees(np.arctan2(D[n][2,1],D[n][1,1])); h=a('Hips'); f=loc.get('Flap',0); s=lambda x: (x+180)%360-180; l=[s(a('Leg'+q)-h) for q in 'LR']
    D['FlapF']=D['Hips']@rx(min(-h*.6,min(l)*.85)+f); D['FlapB']=D['Hips']@rx(max(-h*.5,max(l)*.6)*max(0,cos(radians(h)))**2+f)
    if 'drop' in loc: u,_,v=np.linalg.svd(D['Blade']*(1-loc['drop'])+FLAT*loc['drop']); D['Blade']=u@v   # тесак выпал и лёг плашмя
    return D,mv
RAD=dict(Hips=.34,Spine=.36,Chest=.42,Neck=.24,Head=.5,Clav=.24,Arm=.18,Fore=.16,Hand=.17,Leg=.22,Shin=.15,Foot=.14)
def weights(V,names,H,T):
    W=np.zeros((len(V),len(names)))
    for i,n in enumerate(names):
        r=RAD.get(n) or RAD.get(n[:-1])
        if not r: continue
        w=1/np.maximum(cone(V,H[i],T[i],1e-3,1e-3)/r,.12)**5
        if n[-1] in 'LR': w=w*st(-.04,.1,V[:,0]*(1 if n[-1]=='L' else -1))
        if n[:3] in ('Arm','For','Han'): w=w*(1-inside(cone(V,(.36*np.sign(H[i][0]),.1,1.0),(.36*np.sign(H[i][0]),.1,1.5),.36,.36),.05))   # кисть не тянет бедро
        if n[:-1]=='Leg': w=w*st(1.75,1.35,V[:,2])
        W[:,i]=w
    return W/W.sum(1,keepdims=True)
def fix(V,W,names):   # голова, челюсть и уши твёрдые
    p=sym(V); x,y,z=p.T; e=lambda n: one(names,n)[None]; t=lambda m,n: W+(e(n)-W)*m[:,None]
    W=t(inside(np.minimum(head(p),hair(p))-.0,.05)*st(2.95,3.12,z),'Head'); W=t(inside(head(p)-.03,.04)*(z<3.035+.7*x*x)*(z>2.72)*st(-.55,-.72,y)*st(-1.28,-1.21,y),'Jaw')
    for q,s in (('EarL',1),('EarR',-1)): W=t(st(.46,.75,V[:,0]*s)*(z>3.2),q)
    for q,h in (('HandL',handL),('HandR',handR)): W=t(inside(h(V)-.04,.03),q)
    return W
def bind(o,v,near,inv,names):
    e=lambda n: one(names,n)
    if o=='Eyes': return np.tile(e('Head'),(len(v),1))
    if o=='Ember': return np.where(v[:,:1]<0,e('Blade'),e('Lamp'))
    if o=='Metal':
        def f(q,i):
            c=q.mean(0)
            if c[2]>3.25: return e('EarL' if c[0]>0 else 'EarR')
            if c[0]>.3: return .65*e('ClavL')+.35*e('ArmL') if c[2]>2.4 else e('Lamp')
            return e('Hips') if abs(c[0])<.3 else e('Blade')
        return islands(v,inv,f)
    if o=='Bone':
        def f(q,i):
            c=q.mean(0); x=abs(c[0])
            if c[2]>2.95 and c[1]<-.9: return e('Jaw' if min(abs(x-.095),abs(x-.215))<min(abs(x-.035),abs(x-.148),abs(x-.29)) else 'Head')
            return e('Chest') if c[2]>2 else e('HandL') if c[2]>.6 else e('FootL' if c[0]>0 else 'FootR')
        return islands(v,inv,f)
    W=near(v); z=v[:,2]; t=lambda m,n: W+(n-W)*m[:,None]; p=sym(v)
    W=t((z>2.3)*inside(scarf(v)-.03,.02),e('Chest')); W=W+((.5*e('Chest')+.5*e('Neck'))-W)*((z>2.3)*inside(scarf(v)-.03,.02)*st(2.75,3.0,z)*(v[:,1]<.35))[:,None]
    W=t(inside(blades(v,TAIL,.05)-.03,.02)*st(.25,.5,v[:,1]),e('Tail'))
    m=inside(blades(p,FLAP,.03)-.03,.02)*(z<1.72); W=t(m,e('Hips')); W=t(m*st(1.62,1.35,z)*(v[:,1]<.1),e('FlapF')); W=t(m*st(1.62,1.35,z)*(v[:,1]>=.1),e('FlapB'))
    W=t(inside(band(p,(0,.14,1.68),(.57,.48),.11),.02)*(p[:,0]<.62),e('Hips')); return t(inside(cone(v,HR-UR*.3,HR+UR*.34,.09,.09),.02),e('Blade'))
def P_(hip=8,sp=8,ch=10,neck=-4,head=-20): return dict(Hips=hip,Spine=sp,Chest=ch,Neck=neck,Head=head)
AL,AR=(8,8,34,6,0),(16,14,30,0,0)
def ears(a,b=None): b=a if b is None else b; return dict(EarL=(0,-a[0],-a[1]),EarR=(0,b[0],b[1]))   # (вверх, назад)
def idle(t):   # пружинит на полусогнутых, озирается, поигрывает тесаком
    b=S_(t,2); c=S_(t); n=max(0,S_(t,1,.1))**6
    return solve(dict(Hips=(8,2*c,0),Spine=(8-b,-1.5*c,2*c),Chest=(10-1.5*b,-1.5*c,4*c),Neck=(-4,0,6*S_(t)),Head=(-20+1.5*b,8*S_(t,2),16*S_(t)),Jaw=4+5*max(0,S_(t,4))*st(.5,.6,t)*st(.95,.85,t),Tail=(3*b,0,3*c),Lamp=(3*b,3*c,0),**ears((3*c,4*b+14*n),(3*c,4*b+14*max(0,S_(t,1,.55))**6)),
        **arms((8+3*b,8,34+4*b,6+6*c,1.5*b),(16+3*b,14+2*c,30+5*c,-18+12*c,1.5*b))),A(.05*c,0,-.15+.03*b))
WT,WS,WD=.72,1.15,.56; RT_,RS_,RD_=.42,1.75,.34
def walk(t):   # крадётся: высоко поднимает ноги и ставит их мягко, голова почти не качается
    w=S_(t,1,-.05); s=cos(2*np.pi*t); b=S_(t,2,-.15)
    return solve(dict(Hips=(12,3*w,6*s),Spine=(12,-1.5*w,-6*s),Chest=(12+1.5*b,-2*w,-9*s),Neck=(-8,0,4*s),Head=(-26-1.5*b,2*w,6*s),Jaw=3,Tail=(5*S_(t,2,.1),0,5*S_(t)),Lamp=(8*S_(t,2,.1),5*S_(t),0),**ears((3*b,6+5*b)),
        **arms((26-20*s,14,62-10*s,14,2),(6+18*s,18,44+8*s,-4+6*s,2))),A(.07*w,0,-.3+.04*b),{'L':step(t,WS,WD,.42,.05,20),'R':step(t+.5,WS,WD,.42,.05,20)})
def run(t):   # несётся пригнувшись, тесак отведён назад, уши прижаты
    w=S_(t,1,-.05); s=cos(2*np.pi*(t-.02)); b=S_(t,2,-.22)
    return solve(dict(Hips=(24+2*b,3*w,8*s),Spine=(14,-2*w,-8*s),Chest=(12+3*b,-3*w,-10*s),Neck=(-14,0,4*s),Head=(-36-3*b,2*w,6*s),Jaw=12+4*b,Tail=(16+14*S_(t,2,.1),0,8*S_(t)),Lamp=(-20+16*S_(t,2,.1),0,0),Flap=6*b,**ears((-8+5*b,34+6*b)),
        **arms((26-46*s,16,78-16*s,10,4),(-22+34*s,24,74+8*s,16,4))),A(.05*w,.05,-.32+.12*b),{'L':step(t,RS_,RD_,.62,.12,30),'R':step(t+.5,RS_,RD_,.62,.12,30)})
def chop(t):   # присел, прыгнул, рубанул сверху и отскочил
    k=lambda *v: key(t,(0,.2,.4,.52,.68,.85,1),v); I=lambda a,b: max(0,sin(np.pi*np.clip((t-a)/(b-a),0,1)))
    return solve(dict(Hips=(k(8,18,-6,30,28,4,8),0,k(0,-16,-12,14,14,2,0)),Spine=(k(8,14,-8,22,20,6,8),0,k(0,-10,-8,8,8,0,0)),Chest=(k(10,8,-14,20,18,8,10),0,k(0,-18,-14,14,14,0,0)),Neck=k(-4,-10,2,-10,-10,-4,-4),Head=(k(-20,-26,8,-46,-42,-18,-20),0,k(0,30,22,-20,-20,0,0)),Jaw=k(4,2,26,34,24,6,4),Tail=k(0,-14,30,46,-6,14,0),Lamp=k(0,10,30,-34,14,-12,0),Flap=k(0,0,-24,18,0,-14,0),
        **ears((k(0,-4,10,-14,-4,4,0),k(0,14,-6,34,20,0,0))),**arms((k(8,20,30,-30,-24,20,8),k(8,30,74,46,40,24,8),k(34,60,24,30,34,50,34),6,k(0,0,8,0,0,2,0)),(k(16,-30,165,122,118,50,16),k(14,30,24,0,0,14,14),k(30,70,44,10,12,40,30),k(-18,-24,-30,-48,-44,-14,-18),k(0,4,10,-4,-4,2,0)))),
        A(0,k(0,.18,-.55,-1.15,-1.15,-.45,0),k(-.15,-.48,.5,-.46,-.48,.1,-.15)),{'L':(k(0,0,-.75,-1.55,-1.55,-.7,0),.75*I(.24,.52)+.35*I(.7,.98),22*I(.24,.5)+14*I(.7,.96)),'R':(k(0,.12,-.3,-.85,-.85,-.3,0),.6*I(.26,.53)+.3*I(.72,1),44*I(.2,.5)+k(0,0,0,16,16,0,0)+20*I(.72,1))})
def hit(t):   # взвизгнул и отпрыгнул
    k=lambda *v: key(t,(0,.2,.5,1),v); j=max(0,sin(np.pi*np.clip(t/.55,0,1)))
    return solve(dict(Hips=(k(8,-12,4,8),0,k(0,12,4,0)),Spine=(k(8,-8,6,8),0,k(0,8,3,0)),Chest=(k(10,-10,8,10),k(0,-8,-3,0),k(0,12,4,0)),Neck=k(-4,-14,-2,-4),Head=(k(-20,-30,-8,-20),k(0,-14,6,0),k(0,24,-6,0)),Jaw=k(4,30,12,4),Tail=k(0,-26,20,0),Lamp=k(0,-36,20,0),Flap=k(0,-20,8,0),
        **ears((k(0,-30,-16,0),k(0,40,24,0))),**arms((k(8,50,24,8),k(8,54,20,8),k(34,70,50,34),6,k(0,8,3,0)),(k(16,-10,8,16),k(14,46,22,14),k(30,50,40,30),k(-18,-4,-10,-18),k(0,8,3,0)))),A(0,k(0,.45,.3,0),k(-.15,.12,-.3,-.15)),{'L':(k(0,.4,.3,0),.32*j,20*j),'R':(k(0,.55,.35,0),.24*j,26*j)})
def faint(t):   # зашатался, рухнул на спину, ноги подбросило, уши обвисли
    k=lambda *v: key(t,(0,.2,.42,.56,.72,.86,1),v)
    return solve(dict(Hips=(k(8,-4,-34,-92,-88,-90,-90),k(0,6,2,0,0,0,0),k(0,8,4,0,0,0,0)),Spine=k(8,-6,-6,2,-3,-3,-3),Chest=k(10,-8,2,2,-5,-5,-5),Neck=(k(-4,-10,16,-4,10,8,8),0,0),Head=(k(-20,-24,16,-8,6,0,0),k(0,10,-8,10,20,22,22),k(0,14,-12,6,12,14,14)),Jaw=k(4,18,26,30,14,16,16),Tail=k(0,20,30,-50,-50,-48,-48),Lamp=k(0,10,30,40,10,14,14),Flap=k(0,-6,-10,0,0,0,0),drop=k(0,0,.1,.7,1,1,1),
        **ears((k(0,-10,10,-4,-24,-24,-24),k(0,20,-20,10,16,14,14))),**arms((k(8,50,110,30,-8,-14,-14),k(8,40,60,64,62,62,62),k(34,40,30,0,-38,-44,-44),k(6,0,0,0,-10,-10,-10),0),(k(16,30,90,20,-12,-18,-18),k(14,50,70,60,52,52,52),k(30,30,30,0,-38,-46,-46),k(-18,0,0,0,0,0,0),0))),
        A(0,k(0,.1,.5,.85,.85,.85,.85),k(-.15,-.1,-.5,-1.0,-.95,-1.0,-1.0)),{'L':(k(0,.2,.1,-.15,-.3,-.4,-.4),k(0,0,.25,.95,.35,.0,0),k(0,0,-20,-70,-60,-64,-64)),'R':(k(0,0,-.05,-.3,-.1,-.05,-.05),k(0,.15,.12,.7,.2,0,0),k(0,14,-10,-60,-30,-26,-26))})
ANIMS={'Idle':(2.6,idle),'Walk':(WT,walk),'Run':(RT_,run),'Attack':(1.1,chop),'Hit':(.5,hit),'Faint':(1.4,faint)}; SPEED={'Walk':WS/(WD*WT),'Run':RS_/(RD_*RT_)}; CAM=(2.5,20)
