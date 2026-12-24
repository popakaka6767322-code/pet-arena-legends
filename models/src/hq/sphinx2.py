# Сфинкс: львиное тело в короткой шерсти, львиная морда под полосатым платком, белые крылья с синими и золотыми концами, солнечный диск
from mon import *
W1=old('sphinx'); from sphinx import HC,F_,B_,TL,WR_,WM,SD,trunk; from anim_sphinx import B as BN
U=.565; H_=HC+A(0,-.035,.055); hq=lambda p:(p-H_)/U; FK=dict(jaw=1.,thin=.3,nose=1.05,smile=.2,tilt=.2)
FT=[]
def row(n,L0,L1,f0,f1,w,x0,off,pw):
    for i in range(n): t=i/(n-1); b=WR_+(WM-WR_)*(1-t)**pw+A(off,-.02*off*9,.05*off*9); f=np.radians(f0+(f1-f0)*t); L=L0+(L1-L0)*t; FT.append((b,b+A(x0*(1-.6*t),cos(f)*L,sin(f)*L),w,.1,A(1,-.18,-.1),.05,.12))
row(14,3.15,1.70,69,-16,.40,.56,.0,.8); row(11,2.05,1.15,66,-14,.36,.48,.06,.85); row(10,1.15,.70,62,-12,.30,.36,.12,.9)
TQ=[]; g=np.random.RandomState(2)
for i in range(14): a=2*np.pi*i/14*1.62; o=A(cos(a),sin(a)*.8,0); l=g.uniform(.7,1.0); TQ.append(strip([A(0,3.78,3.2)+o*.06,A(0,3.76,3.2)+o*.24+A(0,0,l*.45),A(0,3.70,3.2)+o*.10+A(0,-.1,l)],o+A(0,0,.2),.20,.04,'lock',7))
def fbody(p0):
    p=sym(p0); d=trunk(p); fa,fb=cat(hq(p)); d=np.minimum(su(d,fa*U,.09),fb*U); r=(.46,.33,.24,.21); d=su(d,chain(p,[(*F_[i],r[i]) for i in range(4)],.12),.18); r=(.6,.4,.24,.2); d=su(d,chain(p,[(*B_[i],r[i]) for i in range(4)],.12),.2)
    d=su(d,paw(p,.72,-1.1,.92),.1); d=su(d,paw(p,.72,1.64,.88),.1); d=su(d,chain(p,TL,.08),.12); d=flesh(d,p,[(*F_[0],.46),(*F_[1],.33),(*F_[2],.24)],.09); d=flesh(d,p,[(*B_[0],.6),(*B_[1],.4),(*B_[2],.24)],.09)
    for i in range(5): d=su(d,cone(p,(.60,-.05+.22*i,3.0),(.52,-.18+.22*i,2.30),.05,.04),.09)
    return np.maximum(d,-p0[...,2])
fc=lambda V:(lambda q:st(-1.35,-1.15,q[:,2])*st(.35,.15,q[:,1]))(hq(sym(V)))
def cbody(V): c=mix(np.broadcast_to(C(206,152,84),V.shape).copy(),C(240,206,144),st(.0,-.8,S.n0[:,2])*.8); c=mix(c,C(150,92,48),st(.3,1,S.n0[:,2])*.45); c=mix(c,C(120,68,38),st(3.0,3.8,V[:,1])*.6); return mix(c,C(248,224,176),fc(V)*np.maximum(st(-.70,-.86,hq(sym(V))[:,2]),st(.30,.16,np.abs(hq(sym(V))[:,0]-.33)+np.abs(hq(sym(V))[:,2]+.12)))*.75)
def pbody(V,c,r,m,e):
    f=fc(V); q=hq(sym(V)); c=mix(c,C(244,222,184),f*st(.05,-.03,np.minimum(ell(q,(.18,-1.03,-.32),(.20,.20,.165)),ell(q,(0,-.82,-.94),(.22,.20,.15))))*.85); dot,_=dots(q*A(1,1,1)*11,5); c=mix(c,C(70,40,30),f*st(.22,.14,dot)*st(.02,-.02,ell(q,(.24,-1.08,-.32),(.13,.16,.10)))); c=mix(c,C(52,26,26),f*st(.02,-.01,ell(q,(0,-1.16,-.11),(.185,.09,.095)))); c=mix(c,C(40,20,20),f*st(.02,.008,cone(q,(0,-1.26,-.20),(0,-1.22,-.40),.012,.012))); w=f*st(.03,-.02,CATMAW(q)); c=mix(c,mix(C(150,34,34),C(46,8,12),st(-1.05,-.75,q[:,1])),w); r=r+(.3-r)*w
    k=np.minimum.reduce([np.abs(ell(q,(.32,-.72,.10),(.17,.2,.10),(0,-14,24)))-.022,cone(q,(.47,-.58,.18),(.68,-.30,.28),.032,.014),chain(q,[(.22,-.84,.02,.026),(.25,-.80,-.18,.022),(.36,-.66,-.30,.006)],.01)]); c=mix(c,C(16,16,26),st(.012,-.006,k)*f); g=np.minimum(ell(q,(0,-.80,.44),(.05,.12,.09)),cone(q,(.09,-.76,.52),(.17,-.74,.40),.02,.012)); return mix(c,C(246,196,90),st(.012,-.006,g)*f),r,m,e
fl=boneflow(BN,skip=[k for k in BN if k[:4] in('Wing',) or k[:3]=='Fan']); sf=lambda V:1-fc(V)
def stripe(V): p=sym(V); q=p-HC; s=np.where(q[...,2]>-.1,np.arctan2(q[...,0],q[...,2]+.35)*4.2+q[...,1]*1.2,q[...,2]*4.6); return st(-.18,.18,np.sin(s*2*np.pi/1.15))
def cnem(V): return mix(np.broadcast_to(C(24,58,150),V.shape).copy(),C(240,184,70),stripe(V))
LAY=lambda i:(i>=14)*1+(i>=25)*1
def cw(t,i,x):
    l=LAY(i); w=np.broadcast_to(C(250,244,228),(len(t),3)); a=mix(mix(w,C(240,186,74),st(.60,.72,t)),C(30,72,176),st(.80,.88,t)); b=mix(mix(w,C(36,96,190),st(.55,.68,t)),C(240,186,74),st(.82,.90,t)); d=mix(w,C(240,186,74),st(.6,.85,t)); return np.where((l==0)[:,None],a,np.where((l==1)[:,None],b,d))
def pdisk(V,c,r,m,e): q=V-SD; n=np.hypot(q[:,0],q[:,2]); k=st(.03,.015,np.abs(n-.86)); return mix(c,C(255,250,214),k),r,m,.65+.35*k
def cgold(V): return np.broadcast_to(C(238,176,62),V.shape).copy()
_w=wing2(FT,[(*WR_,.24),(.95,-.45,4.15,.19),(*WM,.14)],420,.0125,(.2,-.85,2.9),(2.6,3.1,8.1),cw,(.15,.5,.5),cr=.12,tilt=.12)
PARTS=[part('Body',fbody,(-1.3,-2.6,-.02),(1.3,4.0,5.8),.0115,5600,cbody,(None,fur(r=.06,amp=.010,flow=fl,ro=.8,tip=.25,var=.2,dark=.62)),post=then(pbody,bonepaint(hq,cat))),
 part('Nemes',W1.nemes,(-1.4,-2.35,2.9),(1.4,-.4,5.9),.0095,1500,cnem,(None,cloth(.02,DOWN,120,.8)),post=lambda V,c,r,m,e:(lambda k:(c,r+(.32-r)*k,m+.75*k,e))(stripe(V))),
 part('Gold',W1.gold,(-1.2,-3.0,-.02),(1.2,2.6,6.2),.0095,2100,cgold,(None,metal(.24,.85,.006,.14,(120,60,34)))),*_w,
 part('Disk',W1.disk,(-1.6,-1.95,4.0),(1.6,-.8,7.1),.010,760,(255,214,96),(None,glowing(.8,.3)),post=pdisk),
 part('Tuft',None,(-.5,3.3,3.0),(.5,4.3,4.4),.011,0,lambda V:mix(np.broadcast_to(C(92,52,34),V.shape).copy(),C(226,160,74),st(.4,1,nearest(V,TQ)[1])),(None,strips(TQ,f=16,amp=.02,root=.6,var=.3)),strips=TQ,seg=4),
 eye(H_,U,(.32,-.68,.10),(.135,.11,.078),(0,-14,24),iris=(255,214,90),ring=(190,90,10),glow=.8,slit=1.,pup=.45,look=(.35,-1,0))]
CUTS={'Body':160,'Gold':110}
def DENSE(n,p): return 1+1.2*st(4.4,4.6,p[:,2])*st(-1.6,-1.8,p[:,1]) if n=='Body' else np.full(len(p),{'Eyes':2.2,'WingL':.5,'WingR':.5,'Disk':.45,'Tuft':.6,'Gold':.7,'Nemes':.9}[n])
NAME='sphinx'; GLOW=('Disk','Eyes')
