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
def sole(P,J,r=1.):   # подошва: точки лапы, которые оказываются нижними при каком-нибудь её наклоне, от сустава J
    q=P[(np.linalg.norm(P[:,:2]-A(*J[:2]),axis=1)<r)&(P[:,2]<J[2]+.05)][:,1:]-A(*J[1:]); return [tuple(map(float,q[i])) for i in sorted({int((q[:,0]*sin(a)+q[:,1]*cos(a)).argmin()) for a in np.radians(range(-60,91,10))})]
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
    return dict(BONES=Q.BONES,SMOOTH=0,FALL=Q.FALL,SPEED=Q.SPEED,FPS=30,Q=Q,seg=seg,weights=weights,fix=lambda V,W,names:W,APART=getattr(cf,'APART',lambda p,q: p[:5] in('WingB','WingC') and q[:4]!='Wing'),JOIN=getattr(cf,'JOIN',lambda p,q: False),ANIMS=Q.film(moves,only.split(',') if only else None))
def guard(Q,cf,cloud,skip,shape=False):   # точки поверхности по костям: ими проверяем, что тело не уходит под землю
    P=cloud[np.random.default_rng(2).choice(len(cloud),14000)]; N=[n for n in Q.BONES]; d=[]
    for n in N:
        e=[]
        for h,t in [Q.BONES[n][1:]]+([(cf.to(a),cf.to(c)) for a,c in getattr(cf,'SHAPE',{}).get(n,())] if shape else []): h,t=A(*h),A(*t); u=t-h; k=np.clip(((P-h)@u)/(u@u),0,1); e.append(np.linalg.norm(P-h-k[:,None]*u,axis=1))
        d.append(np.min(e,0))
    k=np.argmin(d,0); Q.skin={n:P[k==i][:90]-A(*Q.BONES[n][1]) for i,n in enumerate(N) if (k==i).sum()>5 and n.startswith(('Tail','Wing'))}; Q.guard={n:P[k==i] for i,n in enumerate(N) if (k==i).any() and not n.startswith(skip)}
def quad(cf,cloud):   # четвероногий: BODY, F и B в клетках картинки
    from beast import Beast; from wolfmoves import MOVES,SCENE; K=cf.K; up=lambda J: [tuple(cf.to(j)) for j in J]
    B={b:(p,tuple(cf.to(h)),tuple(cf.to(t))) for b,(p,h,t) in cf.BODY.items()}; F,Bk=up(cf.F),up(cf.B); o=dict(T=1.08,S=1.95,D=.63,lf=.46,lb=.34,drop=.17,RT=.5,RS=2.0,RD=.26,rf=.9,rb=.5,rdrop=.24,hop=.27,flex=.95,mf=.12,mb=-.05,fall=dict(drop=1.42,neck=34,head=4,ff=-62,bf=-52,fy=-.75,by=-.35,tail=-18)); o.update(getattr(cf,'MOVE',{})); c=cloud[(np.abs(cloud[:,0])<.25)&(cloud[:,1]>F[2][1]+.3)&(cloud[:,1]<Bk[1][1])]; o['fall']['drop']=float(np.percentile(c[:,2],1))+.05     # в обмороке ложится на брюхо
    o['fall'].update(getattr(cf,'FALLP',{}))
    Q=Beast(B,F,Bk,{'F':sole(cloud,F[3],getattr(cf,'SOLE',max(1,1.9*K))),'B':sole(cloud,Bk[3],getattr(cf,'SOLE',max(1,1.9*K)))},{},(0,0),(0,0),(0,0),0,scap=tuple(cf.to(cf.SCAP)),spring=getattr(cf,'SPRING',{'Tail':(4.2,.7,0,0),'Ear':(13,.85,0,0),'WingB':(6,.6,0,0),'WingC':(4.5,.55,0,0)}),soft=getattr(cf,'SOFTB',{'Spine':(8,.75),'Chest':(6.5,.65),'Neck':(4.6,.55),'Head':(4.4,.5),'Jaw':(8,.6)}),stand=dict(FL=(-.16,0),FR=(.14,0),BL=(.2,0),BR=(-.12,0)),low=.1,**o)
    guard(Q,cf,cloud,('FFoot','FPaw','FLow','BFoot','BPaw','BLow','Tail','Ear','Wing','Mane')); Q.SPEED={'Walk':Q.o['S']/(Q.o['D']*Q.o['T']),'Run':Q.o['RS']/(Q.o['RD']*Q.o['RT'])}; M=MOVES(Q); import extra; W=dict(getattr(cf,'WINGS',{})); S=getattr(cf,'STYLE','')
    if S=='heads': M=extra.heads(M,getattr(cf,'FACE',{}))
    if S=='fan': M=extra.fan(M,B)
    if hasattr(cf,'GF'): M=extra.calm(M,cf.GF)
    if S=='horns': M=extra.horns(M,*getattr(cf,'HORN',(1,1)))
    if hasattr(cf,'DOWN'): M=extra.down(M,cf.DOWN)
    if W.pop('fly',0): M.update(extra.flying(Q,1.7)); W['fly']=('Walk','Run')
    if W: M=extra.wings(M,**W)
    if hasattr(cf,'SCENE'): M['Scene']=SCENE(Q)      # свой показ особого удара
    return Q,M
def biped(cf,cloud):   # двуногий или парящий: суставы рук и ног в клетках картинки, MOVE задаёт оружие, вес и походку
    from biped import Biped,soles; from bipmoves import MOVES; import extra; K=cf.K; up=lambda J: [tuple(cf.to(j)) for j in J]; v=cf.MOVE; h=v.get('heavy',0); moth=getattr(cf,'MOTH',False)
    B={b:(p,tuple(cf.to(a)),tuple(cf.to(c))) for b,(p,a,c) in cf.BODY.items()}; leg=up(cf.LEG) if cf.LEG else None
    o=dict(HZ=60,weap='claw',off='claw',heavy=0,T=1.1,S=.84,D=.6,L=.13-.03*h,drop=.045,RT=.62,RS=.9,RD=.36,RL=.32-.08*h,rdrop=.09,hop=.065-.03*h); o.update(v)
    sp={'Tail':(3.2,.6,0,.02),'Cape':(2.3,.55,.05,.05),'Coat':(2.6,.6,.015,.03),'Sk':(3.4,.6,.02,.03),'Ear':(7,.6,0,0),'Lamp':(2.4,.3,0,0)}
    if not moth: sp.update(WingB=(6,.6,0,0),WingC=(4.5,.55,0,0))
    sp.update(getattr(cf,'SPRING',{})); Q=Biped(B,leg,{'L':up(cf.ARML),'R':up(cf.ARMR)},soles(cloud,leg,o.get('digi',False),10*K) if leg else {},cf.WEAP,o.get('digi',False),sp,{'Spine':(7,.7),'Chest':(6,.65),'Neck':(5,.55),'Head':(4.6,.5),'Jaw':(8,.6)},**{k:x for k,x in o.items() if k!='digi'})
    for q,J in (('L',cf.ARML),('R',cf.ARMR)):      # крайние точки оружия, щита или пальцев относительно запястья
        E=[p for seg in cf.SHAPE.get('Hand'+q,()) for p in seg]; w=cf.to(J[3]); Q.tips[q]=[(A(*cf.to(p))-w,o.get('wr',.12)) for p in E] or [(A(*cf.to(p))-w,o.get('fr',.12)) for p in J[4:6]]
    guard(Q,cf,cloud,('BFoot','BPaw','Tail','Ear','Wing','Cape','Coat','Sk','Lamp','Hand','Fing','Tip','Thumb'),True); M=MOVES(Q); W=dict(getattr(cf,'WINGS',{}))
    if moth: M=extra.moth(M)
    if W: M=extra.wings(M,**W)
    return Q,M
def bird(cf,cloud):
    from biped import Biped,soles; from birds import MOVES; K=cf.K; up=lambda J: [tuple(cf.to(j)) for j in J]; leg=up(cf.LEG); o=dict(HZ=60,u=leg[0][2]); o.update(cf.MOVE)
    Q=Biped({b:(p,tuple(cf.to(a)),tuple(cf.to(c))) for b,(p,a,c) in cf.BODY.items()},leg,{},soles(cloud,leg,True,10*K),{},True,{'Tail':(4,.6,0,0),'WingB':(7,.65,0,0),'WingC':(5.5,.6,0,0)},{'Spine':(7,.7),'Chest':(6,.65),'Neck':(5,.6),'Head':(5,.6),'Jaw':(8,.6)},**o)
    guard(Q,cf,cloud,('BFoot','BPaw','BLow','Tail','WingB','WingC'),True); return Q,MOVES(Q)
def serp(cf,cloud):
    from serp import Serp,MOVES; K=cf.K; B={b:(p,tuple(cf.to(a)),tuple(cf.to(c))) for b,(p,a,c) in cf.BODY.items()}; S=[n for n in B if n[0]=='S']; o=dict(HZ=60); o.update({k:v for k,v in cf.MOVE.items() if k!='rad'})
    Q=Serp(B,dict(zip(S,[r*K for r in cf.MOVE['rad']])),{},{**{n:(6-.35*i,.65) for i,n in enumerate(n for n in B if n[0]=='N')},'Head':(5,.6),'Jaw':(8,.6),**{n:(6,.8) for n in S}},**o); guard(Q,cf,cloud,('Root',),True); return Q,MOVES(Q)
