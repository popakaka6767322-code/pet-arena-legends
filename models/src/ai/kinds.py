# kinds.py: из описания существа делает то, что ждут bake.py (part) и rig.py с hq_export.py (make)
from aikit import *
def part(n):
    cf=conf(n); f=getattr(cf,'texture',None); z=getattr(cf,'HEAD',None)
    def dense(name,p):
        w=np.ones(len(p)); q=cf.back(p)
        for c,r,s in getattr(cf,'FINE',()): w=np.maximum(w,1+(s-1)*st(r*1.3,r*.7,np.linalg.norm(q-A(*c),axis=1)))
        return w
    return dict(PARTS=[('Body',True,(0,0,0),(0,0,0),.01,.03,getattr(cf,'TRIS',17500),False,None,None)],CUTS={'Body':getattr(cf,'CUTS',240)},AOK=getattr(cf,'AOK',.4),DENSE=dense,NAME='x'+n,SCALE=cf.HG/(10*cf.K),GLOW=())
TORSO=dict(Hips=.9,Spine=.9,Chest=.8)
def sole(P,J,r=1.):   # подошва: крайние точки низа лапы (вперёд и назад) от сустава J
    m=np.linalg.norm(P[:,:2]-A(*J[:2]),axis=1)<r; q=P[m&(P[:,2]<P[m,2].min()+.07)]; return [(float(np.percentile(q[:,1],1)-J[1]),float(-J[2])),(float(np.percentile(q[:,1],99)-J[1]),float(-J[2]))]
def make(n):
    cf=conf(n); K=cf.K; d=np.load(f'{D}/../hq/hi/x{n}2_Body.npz'); cloud=d['V'][::3]; import kinds
    Q,moves=cf.build(kinds,cloud) if hasattr(cf,'build') else getattr(kinds,cf.KIND)(cf,cloud)
    only=os.environ.get('ONLY'); skin={}
    def seg():
        s={b:[(A(*h),A(*t))] for b,(p,h,t) in Q.BONES.items()}
        for b,L in getattr(cf,'SHAPE',{}).items(): s[b]=s[b]+[(cf.to(a),cf.to(c)) for a,c in L]
        for b,L in getattr(cf,'ONLYSHAPE',{}).items(): s[b]=[(cf.to(a),cf.to(c)) for a,c in L]
        return s
    def weights(V,names,H,T):
        from skin import voxel_weights
        o=getattr(cf,'own',None); skin['W']=voxel_weights(cloud,V,names,seg(),{**TORSO,**getattr(cf,'SOFT',{})},getattr(cf,'RES',150),{b:v*K for b,v in getattr(cf,'BIAS',{}).items()},(lambda C,nm,k:o(cf.back(C),nm,k)) if o else None,getattr(cf,'SHARP',())); return skin['W']
    return dict(BONES=Q.BONES,SMOOTH=0,FALL=Q.FALL,SPEED=Q.SPEED,FPS=30,Q=Q,seg=seg,weights=weights,fix=lambda V,W,names:W,APART=getattr(cf,'APART',lambda p,q: p[:5] in('WingB','WingC') and q[:4]!='Wing'),ANIMS=Q.film(moves,only.split(',') if only else None))
def guard(Q,cf,cloud,skip):   # точки поверхности по костям: ими проверяем, что тело не уходит под землю
    P=cloud[np.random.default_rng(2).choice(len(cloud),14000)]; N=[n for n in Q.BONES]; d=[]
    for n in N:
        _,h,t=Q.BONES[n]; h,t=A(*h),A(*t); u=t-h; k=np.clip(((P-h)@u)/(u@u),0,1); d.append(np.linalg.norm(P-h-k[:,None]*u,axis=1))
    k=np.argmin(d,0); Q.guard={n:P[k==i] for i,n in enumerate(N) if (k==i).any() and not n.startswith(skip)}
def quad(cf,cloud):   # четвероногий: BODY, F и B в клетках картинки
    from beast import Beast; from wolfmoves import MOVES; K=cf.K; up=lambda J: [tuple(cf.to(j)) for j in J]
    B={b:(p,tuple(cf.to(h)),tuple(cf.to(t))) for b,(p,h,t) in cf.BODY.items()}; F,Bk=up(cf.F),up(cf.B); o=dict(T=1.08,S=1.95,D=.63,lf=.46,lb=.34,drop=.17,RT=.5,RS=2.0,RD=.26,rf=.9,rb=.5,rdrop=.24,hop=.27,flex=.95,mf=.12,mb=-.05,fall=dict(drop=1.42,neck=34,head=4,ff=-62,bf=-52,fy=-.75,by=-.35,tail=-18)); o.update(getattr(cf,'MOVE',{})); c=cloud[(np.abs(cloud[:,0])<.25)&(cloud[:,1]>F[2][1]+.3)&(cloud[:,1]<Bk[1][1])]; o['fall']['drop']=float(np.percentile(c[:,2],1))+.05     # в обмороке ложится на брюхо
    o['fall'].update(getattr(cf,'FALLP',{}))
    Q=Beast(B,F,Bk,{'F':sole(cloud,F[3],max(1,1.9*K)),'B':sole(cloud,Bk[3],max(1,1.9*K))},{},(0,0),(0,0),(0,0),0,scap=tuple(cf.to(cf.SCAP)),spring=getattr(cf,'SPRING',{'Tail':(4.2,.7,0,0),'Ear':(8,.7,0,0),'WingB':(6,.6,0,0),'WingC':(4.5,.55,0,0)}),soft=getattr(cf,'SOFTB',{'Spine':(8,.75),'Chest':(6.5,.65),'Neck':(4.6,.55),'Head':(4.4,.5),'Jaw':(8,.6)}),stand=dict(FL=(-.16,0),FR=(.14,0),BL=(.2,0),BR=(-.12,0)),low=.1,**o)
    guard(Q,cf,cloud,('FFoot','FPaw','FLow','BFoot','BPaw','BLow','Tail','Ear','Wing','Mane')); Q.SPEED={'Walk':Q.o['S']/(Q.o['D']*Q.o['T']),'Run':Q.o['RS']/(Q.o['RD']*Q.o['RT'])}; M=MOVES(Q); import extra; W=dict(getattr(cf,'WINGS',{})); S=getattr(cf,'STYLE','')
    if S=='heads': M=extra.heads(M)
    if hasattr(cf,'GF'): M=extra.calm(M,cf.GF)
    if S=='horns': M=extra.horns(M,*getattr(cf,'HORN',(1,1)))
    if hasattr(cf,'DOWN'): M=extra.down(M,cf.DOWN)
    if W.pop('fly',0): M.update(extra.flying(Q,1.7)); W['fly']=('Walk','Run')
    if W: M=extra.wings(M,**W)
    return Q,M
