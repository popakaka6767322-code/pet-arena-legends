# Скелет и движения морского змея: от основания шеи одна цепочка идёт к голове, другая к кончику хвоста
from rigkit import *
from serpent import PT,LEN,HS,FR,DT,DI,hd,O
IB=37; TL=[37,34,31,28,25,22,19,16,13,10,7,4,0]; NK=[37,41,45,49,53,56,59]
B={'Root':(None,tuple(PT[IB,:3]),tuple(PT[IB,:3]+A(0,0,.6)))}
for i,(a,b) in enumerate(zip(TL,TL[1:])): B['S%d'%(i+1)]=('S%d'%i if i else 'Root',tuple(PT[a,:3]),tuple(PT[b,:3]))
for i,(a,b) in enumerate(zip(NK,NK[1:])): B['N%d'%(i+1)]=('N%d'%i if i else 'Root',tuple(PT[a,:3]),tuple(PT[b,:3]))
B['Head']=('N6',tuple(PT[59,:3]),(0,-2.9,5.0)); B['Jaw']=('Head',tuple((A(0,-1.45,4.85)-O)*HS+O),tuple((A(0,-2.42,4.4)-O)*HS+O))
for s,x in (('L',1),('R',-1)):
    for n,par,(o,t) in (('Frill','Head',FR[0]),('Fin','N3',FR[1])): B[n+s]=(par,(o[0]*x,o[1],o[2]),(t[2][0]*x,t[2][1],t[2][2]))
BONES,SMOOTH,names_=B,2,list(B)
def arc(V):   # номер точки оси тела, ближайшей к вершине
    best=np.full(len(V),9.); u=best.copy()
    for i in range(59):
        a,b=PT[i,:3],PT[i+1,:3]; t=np.clip((V-a)@(b-a)/((b-a)@(b-a)),0,1); d=np.linalg.norm(V-a-t[:,None]*(b-a),axis=1)-(PT[i,3]+(PT[i+1,3]-PT[i,3])*t); m=d<best; best=np.where(m,d,best); u=np.where(m,i+t,u)
    return u
def spread(u,names):
    ch=[('S%d'%(i+1),TL[i+1],TL[i]) for i in range(12)]+[('N%d'%(i+1),NK[i],NK[i+1]) for i in range(6)]; W=np.zeros((len(u),len(names)))
    for n,a,b in ch: c=(a+b)/2; W[:,names.index(n)]=np.clip(1-np.abs(u-c)/(b-a),0,None)
    W[:,names.index('S12')]+=(u<2); W[:,names.index('N6')]+=(u>57.5); return W/W.sum(1,keepdims=True)
def weights(V,names,H,T): return spread(arc(V),names)
def fix(V,W,names):
    m=st(-.7,-1.2,V[:,1])*(V[:,2]>4.1); W=W*(1-m)[:,None]; W[:,names.index('Head')]+=m; p=hd(sym(V)); m=st(-1.42,-1.72,p[:,1])*(p[:,2]<np.interp(p[:,1],[-2.8,-2.5,-2.0,-1.62],[4.4,4.62,4.78,4.86]))*(V[:,2]>3.8)*(V[:,1]<-1.2); m=m*(p[:,2]>4.0); W=W*(1-m)[:,None]; W[:,names.index('Jaw')]+=m; return W
def bind(o,v,near,inv,names):
    if o=='Eyes': return np.tile(one(names,'Head'),(len(v),1))
    if o=='Bone': return islands(v,inv,lambda q,i: one(names,'Jaw' if min(np.linalg.norm(hd(sym(q.mean(0)[None]))[0]-A(*c)) for c in ((.145,-2.48,4.58),(.225,-2.165,4.62)))<.08 else 'Head'))
    def f(q,i):
        c=q.mean(0)
        if abs(c[0])<1 and c[1]>.4: g=np.stack([cone(q,a,b,.05,.05) for a,b in DT],1); g=1/np.maximum(g,.05)**4; return spread((g@A(*DI))/g.sum(1),names)
        n,o,par=('Frill',FR[0][0],'Head') if c[2]>4.3 else ('Fin',FR[1][0],'N3'); s='L' if c[0]>0 else 'R'; m=st(.05,.45,np.linalg.norm(sym(q)-A(*o),axis=1))[:,None]; return m*one(names,n+s)+(1-m)*one(names,par)
    r=np.zeros((len(v),len(names)))
    for i in range(inv.max()+1): r[inv==i]=f(v[inv==i],i)
    return r
REST=[np.degrees(np.arctan2(*(PT[b,:3]-PT[a,:3])[[1,0]])) for a,b in zip(TL,TL[1:])]; SEG=[(LEN[a]+LEN[b])/2 for a,b in zip(TL,TL[1:])]
REST=list(np.degrees(np.unwrap(np.radians(REST))))
JZ=[PT[i,2] for i in TL]; GZ=[PT[i,3]*.93 for i in TL]; SL=[np.linalg.norm(PT[b,:3]-PT[a,:3]) for a,b in zip(TL,TL[1:])]; pit=lambda z,i: np.degrees(np.arcsin((z[i+1]-z[i])/SL[i])); DROP=JZ[0]-GZ[0]
def solve(loc,mv=(0,0,0),tail=None,flat=False):   # flat: тело распрямлено и лежит на земле, а не на своём кольце
    """tail: направление каждого звена хвоста в градусах (90 = прямо назад); None: лежит кольцом"""
    D={}
    for n,(par,h,t) in B.items(): D[n]=(D[par] if par else np.eye(3))@rot(loc.get(n,0))
    if tail: 
        for i in range(12): D['S%d'%(i+1)]=rz(tail[i])@ry(pit(JZ,i)-pit(GZ,i) if flat else 0)@rz(-REST[i])
    return D,A(*mv)
def fins(a,b): return dict(FrillL=(0,0,-a),FrillR=(0,0,a),FinL=(0,0,-b),FinR=(0,0,b))   # плюс прижимает назад
def coil(a,t,p=0): return [r+a*(i/11)*S_(t,1,p-.07*i) for i,r in enumerate(REST)]
def neck(*v): return {'N%d'%(i+1):x for i,x in enumerate(v)}
def idle(t):
    w=lambda i,a: (1.6*S_(t,1,-.06*i),0,a*S_(t,1,.2-.09*i)); return solve(dict(**{'N%d'%i:w(i,3.2) for i in range(1,7)},Head=(-7*S_(t,1,-.4),0,-7*S_(t,1,-.25)),Jaw=2+4*S_(t,1,.2),**fins(5*S_(t),8*S_(t,1,-.15))),(0,0,0),coil(5,t))
BASE=90-360*round((90-REST[0])/360) if abs(90-REST[0])>180 else 90
def slither(t,A0,lam,lean):   # волна бежит к хвосту со скоростью движения, поэтому тело не скользит вбок
    tail=[]; s0=LEN[IB]
    for i in range(12): m=st(0,3.2,i+.6); s=s0-SEG[i]; tail.append(REST[0]+(BASE-REST[0])*m+A0*m*cos(2*np.pi*(s/lam-t)))
    y=.16*A0/38*lam/5*S_(t); w=lambda i: (lean[i-1]+1.5*S_(t,2,-.05*i),0,A0*.16*S_(t,1,.1-.08*i)); return tail,y,{'N%d'%i:w(i) for i in range(1,7)}
def walk(t): tail,x,n=slither(t,36,5.0,(3,3,3,0,-2,-3)); return solve(dict(**n,Head=(-4+2*S_(t,2),0,-7*S_(t,1,-.3)),Jaw=3+3*S_(t,2),**fins(6+5*S_(t,2),10+8*S_(t,1))),(x,0,-DROP),tail,True)
def run(t): tail,x,n=slither(t,32,6.4,(14,12,10,2,-8,-12)); return solve(dict(**n,Head=(-14+3*S_(t),0,-6*S_(t,1,-.3)),Jaw=9+4*S_(t,1,.2),**fins(26+5*S_(t),34+7*S_(t,1,.3))),(x,0,-DROP),tail,True)
def strike(t):
    k=lambda *v: key(t,(0,.36,.5,.58,.72,1),v); sh=9*S_(t*6)*st(.54,.58,t)*st(.78,.66,t)
    return solve(dict(**neck((k(0,-12,11,14,11,0),0,0),(k(0,-16,13,16,13,0),0,0),(k(0,-12,11,14,11,0),0,0),(k(0,4,6,6,4,0),0,0),(k(0,14,-6,-8,-6,0),0,0),(k(0,16,-14,-16,-12,0),0,sh)),Head=(k(0,8,-52,-34,-28,0),sh,sh),Jaw=k(0,8,34,-12,-8,0),**fins(k(0,-16,-22,14,8,0),k(0,-14,30,34,20,0))),(0,k(0,.25,-.9,-1.1,-.95,0),0),coil(5*sin(np.pi*t),t*2))
def hit(t):
    k=lambda *v: key(t,(0,.2,.45,1),v); return solve(dict(**neck(*[(k(0,-7,-3,0),0,k(0,-5,3,0))]*4,(k(0,-10,4,0),0,k(0,-10,6,0)),(k(0,-10,6,0),0,k(0,-12,8,0))),Head=(k(0,-8,14,0),14*S_(t*2.5)*(1-t),0),Jaw=k(0,28,10,0),**fins(k(0,34,18,0),k(0,30,16,0))),(0,k(0,.18,.1,0),0),coil(7*(1-t)*min(1,t*4),t))
def faint(t):
    k=lambda *v: key(t,(0,.22,.55,.68,.85,1),v); f=lambda a,b,z=0: (k(0,a,b*.62,b*1.04,b,b),0,k(0,0,z*.4,z,z,z))
    return solve(dict(**neck(f(-6,FA*1.2,-8),f(-8,FA*1.2,-8),f(-8,FA,-6),f(-6,FA*.5,8),f(-6,-6,10),f(-4,-14,12)),Head=(k(0,-10,2,-14,-12,-12),k(0,0,8,16,18,18),0),Jaw=k(0,22,16,8,12,12),**fins(k(0,-10,20,30,34,34),k(0,-10,24,36,40,40))),(0,k(0,.1,0,0,0,0),0),coil(4*(1-t),t))
def headz(D,mv):   # высота нижней челюсти
    p={}
    for n,(par,h,t) in B.items(): p[n]=p[par]+D[par]@(A(*h)-A(*B[par][1])) if par else A(*h)+mv
    j=B['Jaw']; return min((p['Jaw']+D['Jaw']@(A(0,y,z)-A(*j[1])))[2] for y,z in ((-2.8,4.05),(-2.2,4.2),(-1.6,4.4)))
FA=min(np.arange(10,40,.5),key=lambda v:(globals().__setitem__('FA',v),abs(headz(*faint(1))-.05))[1])   # наклон шеи, при котором голова ложится ровно на землю
def spout(t):   # поднял голову, набрал воды и выпустил струю
    k=lambda *v: key(t,(0,.32,.46,.76,1),v); w=2.5*S_(t*8)*st(.44,.5,t)*st(.82,.72,t)
    return solve(dict(**neck((k(0,-9,6,5,0),0,0),(k(0,-12,8,7,0),0,0),(k(0,-9,8,7,0),0,0),(k(0,0,4,4,0),0,0),(k(0,8,-4,-4,0),0,0),(k(0,12,-10,-8,0),0,w)),Head=(k(0,14,-20,-16,0),0,w),Jaw=k(0,2,38,34,0),**fins(k(0,20,-24,-20,0)+2*w,k(0,16,-18,-14,0))),(0,k(0,.2,-.35,-.3,0),0),coil(6*sin(np.pi*t),t*2))
def rise(t):   # вытянулся вверх, расправил плавники, закачался
    k=lambda *v: key(t,(0,.3,.7,1),v); w=S_(t,2)*st(.2,.35,t)*st(.9,.7,t)
    return solve(dict(**neck((k(0,-4,-4,0),0,6*w),(k(0,-6,-6,0),0,6*w),(k(0,-8,-8,0),0,4*w),(k(0,-6,-6,0),0,-4*w),(k(0,-4,-4,0),0,-6*w),(k(0,-2,-2,0),0,-6*w)),Head=(k(0,-16,-18,0),0,-6*w),Jaw=k(0,22,24,0),**fins(k(0,-30,-30,0)+6*S_(t*8)*st(.2,.35,t)*st(.9,.7,t),k(0,-28,-28,0))),(0,0,0),coil(12*sin(np.pi*t),t*2))
def tide(t):   # откинулся, закрутился и обрушился всей шеей
    T=(0,.24,.42,.52,.58,.76,1); k=lambda *v: key(t,T,v); z=k(0,18,-22,0,0,0,0); sh=5*S_(t*8)*st(.56,.6,t)*st(.8,.7,t)
    return solve(dict(**neck((k(0,-14,-16,16,20,16,0),0,z*.6),(k(0,-16,-18,18,22,18,0),0,z*.6),(k(0,-14,-16,14,18,14,0),0,z*.5),(k(0,-4,-4,8,10,8,0),0,z*.3),(k(0,8,10,-4,-6,-4,0),0,0),(k(0,16,18,-14,-20,-14,0),0,sh)),Head=(k(0,14,16,-50,-44,-30,0),sh,sh),Jaw=k(0,10,36,40,6,2,0),**fins(k(0,-20,-34,-20,18,8,0),k(0,-20,-30,10,40,24,0))),(0,k(0,.35,.4,-.9,-1.2,-1.0,0),0),coil(14*sin(np.pi*t),t*3))
ANIMS={'Idle':(3.,idle),'Walk':(2.,walk),'Run':(.4,run),'Attack':(1.2,strike),'Hit':(.5,hit),'Faint':(1.4,faint),'Cast':(1.2,spout),'Buff':(1.3,rise),'Ultimate':(1.6,tide)}; SPEED={'Walk':2.5,'Run':16.}; CAM=(2.6,27)
