# Небесный олень: сухие мышцы под короткой шерстью, грива, золотые руны и рога, которые светятся к концам
from human import *
W1=old('stag'); from stag import PV,HS,hd; from anim_stag import B as BN
HQ=tufts_(W1.RF+W1.HAIR,1.,.045,'lock',4,.1); W1.RF=[]; W1.HAIR=[]
FL_=[(.45,-.75,3.45,.48),(.52,-.48,2.5,.28),(.52,-.62,1.5,.185)]; BL_=[(.44,1.5,3.55,.57),(.56,1.08,2.6,.37),(.54,1.8,1.65,.195)]
def fbody(p0):
    p=sym(p0); d=W1.body(p0); d=flesh(d,p,FL_,.09); d=flesh(d,p,BL_,.09); h=hd(p); d=su(d,cone(h,(.13,-2.42,5.70),(.33,-1.98,5.76),.045,.05)*HS,.04); d=su(d,cone(h,(.10,-2.55,5.44),(.12,-2.95,5.27),.05,.045)*HS,.05); d=ss(d,ell(h,(.085,-3.13,5.30),(.035,.05,.04))*HS,.03)
    d=ss(d,cone(h,(.0,-3.15,5.14),(.16,-2.70,5.20),.012,.012)*HS,.03)                                                                          # рот
    for i in range(5): d=su(d,cone(p,(.52,.0+.22*i,3.95),(.44,-.12+.22*i,3.20),.055,.04),.08)
    d=su(d,cone(p,(.18,-1.0,4.1),(.24,-1.62,5.1),.11,.10),.10); return np.maximum(d,.12-p0[...,2])                                                # жила шеи
cb=grade(W1.cbody,1.3,1.,1.1); fl=boneflow(BN)
def cbody(V): d,t,x,i=nearest(V,HQ); return mix(cb(V),mix(np.broadcast_to(C(226,206,178),V.shape),C(255,250,236),st(.1,.8,t)),st(.02,.0,d))
SW=lambda c:st(.38,.6,c[:,0]-c[:,2])*st(.86,.97,c[:,0])
def pant(V,c,r,m,e): t=np.clip((V[:,2]-5.9)/2.4,0,1); return c,r,m,e+.75*st(.45,1.,t)
PARTS=[part('Body',fbody,(-1.7,-3.5,0),(1.7,3.0,6.4),.0135,5600,cbody,(None,fur(r=.075,amp=lambda V:.014+.020*st(-.8,-1.3,V[:,1])*st(5.2,4.7,V[:,2]),flow=fl,tip=.2,var=.18)),(on(HQ),strips(HQ,f=14,amp=.014,root=.72,var=.22)),post=runeglow(cb,SW),strips=HQ),
 part('Antlers',W1.antl,(-2.4,-2.6,5.7),(2.4,-.6,8.8),.0105,2100,grade(W1.cant,1.25,1.,1.05),(None,wood(const(0,0,1),.02,9,.5,n=9,step=.05)),post=pant),
 part('Halo',W1.halo,(-1.2,-1.5,6.0),(1.2,-.6,8.3),.0095,760,(255,220,120),(None,glowing(.85,.3))),
 part('Gold',W1.gold,(-1.0,-2.2,-.05),(1.0,1.9,5.0),.0105,2300,grade(W1.cgold,1.25,1.02,1.),(None,metal(.26,.85,.005,.12,(110,52,40))),post=lambda V,c,r,m,e:(lambda b:(lambda w:(c,r-.1*w,m*(1-w),e+.8*w))(st(.1,.25,b[:,2]-b[:,0])))(W1.cgold(V))),
 part('Eyes',W1.eyes,(-.6,-2.6,5.3),(.6,-2.1,5.9),.0055,200,(255,232,150),(None,plain(.08)),post=beye(hd,(.285,-2.26,5.55),(.05,.105,.052),(0,-15,16),(1,2),(255,206,90),(150,76,10),.7,pup=.40))]
CUTS={'Body':170,'Antlers':90,'Gold':90}
def DENSE(n,p): return 1+.8*st(5.1,5.3,p[:,2]) if n=='Body' else np.full(len(p),{'Halo':.4,'Eyes':2.,'Antlers':.75,'Gold':.8}[n])
NAME='stag'; GLOW=('Halo','Eyes')
