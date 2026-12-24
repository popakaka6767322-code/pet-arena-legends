# Теневая пантера: гладкая шерсть с лиловым отливом, сухие мышцы, дым стекает со спины и хвоста
from human import *
W1=old('panther'); from panther import PV,HS,SM,hd; from anim_panther import B as BN
HQ=tufts_(W1.HAIR,.9,.03,'lock',3,.1); W1.HAIR=[]
FL_=[(.55,-.85,2.5,.5),(.68,-.42,1.65,.34),(.68,-.75,.88,.23)]; BL_=[(.48,1.65,2.45,.6),(.68,1.18,1.65,.39),(.67,2.15,1.0,.2)]
def fbody(p0):
    p=sym(p0); d=W1.body(p0); d=flesh(d,p,FL_,.09); d=flesh(d,p,BL_,.09); h=hd(p)
    for i in range(5): d=su(d,cone(p,(.55,-.10+.22*i,2.85),(.48,-.22+.22*i,2.10),.05,.04),.08)
    d=su(d,cone(h,(.10,-2.80,3.62),(.40,-2.40,3.76),.045,.05)*HS,.04); d=su(d,ell(h,(.10,-2.93,3.33),(.11,.10,.085))*HS,.03)          # брови, подушечки усов
    for i in range(3): d=ss(d,cone(h,(.05,-2.76+.10*i,3.63+.02*i),(.17,-2.72+.10*i,3.60+.03*i),.010,.008)*HS,.025)                       # морщины носа
    return np.maximum(d,-p0[...,2])
cb=grade(W1.cbody,1.35,1.02,1.12); fl=boneflow(BN)
def cbody(V): d,t,x,i=nearest(V,HQ); return mix(cb(V),mix(np.broadcast_to(C(50,38,82),V.shape),C(176,140,240),st(.4,1,t)),st(.02,.0,d))
SW=lambda c:np.maximum(st(.30,.50,c[:,2]-c[:,1])*st(.72,.92,c[:,2]),st(.84,.93,c[:,0])*st(.85,.95,c[:,2]))
def socket(V,c,r,m,e): k=st(.13,.09,np.abs(ell(hd(sym(V)),(.28,-2.68,3.53),(.25,.175,.12),(0,-28,28))))*(V[:,2]>3); return mix(c,C(20,9,36),k*.9),r,m,e*(1-k)   # тёмная глазница
def smt(p):
    t=np.full(len(p),1.); D=t*9
    for w in SM:
        q=A(*w); m=np.all((p>q[:,:3].min(0)-.4)&(p<q[:,:3].max(0)+.4),axis=1)
        if not m.any(): continue
        for i,(a,b) in enumerate(zip(w,w[1:])): d=cone(p[m],a[:3],b[:3],a[3],b[3]); u=A(*b[:3])-A(*a[:3]); s=(i+np.clip((p[m]-A(*a[:3]))@u/(u@u),0,1))/(len(w)-1); k=d<D[m]; tt=t[m]; dd=D[m]; tt[k]=s[k]; dd[k]=d[k]; t[m]=tt; D[m]=dd
    return t
def csm(V): t=np.clip(smt(V)+.25*(noise(V*3,4)-.5),0,1); c=mix(np.broadcast_to(C(38,18,74),V.shape).copy(),C(120,44,214),st(.05,.5,t)); return mix(c,C(220,140,255),st(.5,1,t))
def psm(V,c,r,m,e): return c,r,m,e+.75*st(.35,.9,c[:,0]*.5+c[:,2]*.5)
def pbone(V,c,r,m,e): h=hd(sym(V)); k=(h[:,1]>-2.3)*(V[:,2]>3); t=st(-2.0,-.6,h[:,1]); return c,r,m,e+k*.6*st(.55,1,t)
PARTS=[part('Body',fbody,(-1.6,-3.8,-.1),(1.6,4.2,4.8),.0125,5600,cbody,(None,fur(r=.07,amp=.016,flow=fl,ro=.55,tip=.3,var=.2,dark=.62)),(on(HQ),strips(HQ,f=14,amp=.012,root=.7,var=.2)),post=then(runeglow(cb,SW),socket),strips=HQ),
 part('Smoke',W1.smoke,(-1.7,-1.9,0),(1.9,7.4,6.8),.0135,3000,csm,(None,cloth(.05,DOWN,0,.9,2.4)),post=psm),
 part('Bone',W1.bone,(-1.3,-3.6,-.05),(1.3,2.0,5.2),.0085,1700,grade(W1.cbone,1.3,1.,1.05),(None,horn(lambda V:V[:,1]*.25,26,.012,.4)),(lambda V:((hd(sym(V))[:,1]<-2.2)&(V[:,2]>1.5))*1.,bone(amp=.002,ks=.5)),post=pbone),
 part('Eyes',W1.eyes,(-.7,-3.2,3.5),(.7,-2.5,4.1),.0055,200,(200,110,255),(None,plain(.08)),post=beye(hd,(.285,-2.675,3.535),(.175,.09,.068),(0,-28,28),(0,2),(214,130,255),(90,20,170),1.,slit=.6,pup=.42))]
CUTS={'Body':170,'Smoke':120,'Bone':80}
def DENSE(n,p): return 1+.9*st(-1.9,-2.3,p[:,1])*st(2.6,2.9,p[:,2]) if n=='Body' else np.full(len(p),{'Smoke':.45,'Eyes':1.9,'Bone':.85}[n])
NAME='panther'; GLOW=('Eyes',)
