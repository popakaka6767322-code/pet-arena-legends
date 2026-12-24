# Лесной дух: корни с корой и мхом, резная маска, плащ из живых листьев, в груди светится сердце
from human import *
W1=old('spirit'); from spirit import LV as LV0,LO,CAGE,TAILS; from anim_spirit import B as BN
LQ=quills(LV0,1.05,.022,'leaf',7,.12); OQ=quills(LO,1.,.02,'leaf',5)
for s in LQ+OQ: s['seg']=3
RN=np.random.RandomState(3).uniform(size=(400,3))
def cleaf(Q,gold):
    def f(V):
        d,t,x,i=nearest(V,Q); r=RN[i]; k=np.clip(t+.6*(r[:,0]-.5)+gold,0,1); c=mix(mix(np.broadcast_to(C(22,84,58),V.shape).copy(),C(72,150,54),st(0,.45,k)),C(240,164,40),st(.5,1.0,k)); c=mix(c,C(206,64,28),st(.8,1.15,k+.35*r[:,1])*.8); return c*(.78+.4*r[:,2])[:,None]
    return f
fl=boneflow(BN,rev=(),down=.6,sig=.25,skip=[k for k in BN if k[:4]=='Cape' or k[:3]=='Orb'])
def body(p0): d=W1.body(p0); p=sym(p0); return su(d,cone(p,(.05,-.1,3.62),(.50,-.03,3.72),.05,.06),.05)     # ключицы-корни
def mask(p0):
    p=sym(p0); d=W1.mask(p0); q=p.copy(); q[...,1]=p[...,1]-.56*p[...,0]**2
    for i in range(3): d=su(d,cone(q,(.40-.03*i,-.62,4.00-.13*i),(.24-.03*i,-.70,3.98-.13*i),.012,.02),.02)                    # насечки на щеках
    d=su(d,cone(q,(.03,-.70,3.70),(.12,-.68,3.73),.018,.012),.02); return ss(d,cone(q,(.0,-.70,5.02),(.0,-.72,4.72),.014,.010),.02)
gn=lambda c:st(.10,.30,c[:,1]-c[:,0])
def pmask(V,c,r,m,e): b=W1.cmask(V); w=gn(b); return mix(c,C(120,255,220),w),r,m,np.maximum(e,w*.85)
HT=A(0,0,3.0)
def pbody(V,c,r,m,e):   # изнутри светит сердце, в трещинах рук и рогов тоже свет
    b=W1.cbody(V); w=gn(b)*st(.0,-.3,S.c0)*.9; g=np.exp(-(np.linalg.norm((V-HT)*A(1,1,.8),axis=1)/.42)**2)*(.5+.5*np.clip((S.n0*(HT-V)).sum(1)*4,0,1)); return mix(c,C(110,255,214),np.clip(w+g*.5,0,1)),r,m,np.clip(e+w*.8+g*.45,0,1)
PARTS=[part('Body',body,(-1.75,-1.2,.35),(1.75,1.0,6.6),.0125,5200,grade(W1.cbody,1.25,1.05,1.1),(None,wood(fl,.035,12,.85,moss=.75,n=9,step=.05)),post=pbody),
 part('Mask',mask,(-.6,-1.0,3.25),(.6,-.2,5.25),.0075,1700,lambda V:grade(W1.cmask,1.2,1.0,1.05)(V)*(1-gn(W1.cmask(V)))[:,None]+C(224,208,178)*gn(W1.cmask(V))[:,None],(None,wood(const(0,0,1),.007,16,.55,n=12,step=.04)),post=pmask),
 part('Leaves',None,(-1.9,-1.1,.6),(1.9,1.6,6.9),.012,0,cleaf(LQ,0.),(None,strips(LQ,kind='leaf',f=26,amp=.012,ro=.55,root=.8,var=.2)),strips=LQ,seg=3),
 part('Loose',None,(-1.6,-1.5,1.7),(1.6,1.7,4.1),.010,0,cleaf(OQ,.3),(None,strips(OQ,kind='leaf',f=26,amp=.010,ro=.55,root=.8,var=.2)),strips=OQ,seg=3),
 part('Glow',W1.glow,(-1.6,-1.6,1.9),(1.6,1.7,6.7),.011,700,W1.cglow,(None,glowing(1.,.3))),
 part('Eyes',W1.eyes,(-.45,-.85,4.2),(.45,-.45,4.65),.005,160,W1.ceyes,(None,glowing(1.,.2)))]
CUTS={'Body':190,'Mask':70}
def DENSE(n,p): return np.full(len(p),{'Mask':1.7,'Leaves':.85,'Loose':.6,'Glow':.4,'Eyes':1.}.get(n,1.))
NAME='spirit'; GLOW=('Glow','Eyes')
