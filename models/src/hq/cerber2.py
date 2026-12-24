# Цербер: три оскаленные головы, шерсть клочьями, под шкурой тлеет огонь, кованые ошейники, хвост-змея в чешуе
from human import *
W1=old('cerber'); from cerber import HC,HL,NB,FR,TP,F_,B_,loc,three; from anim_cerber import B as BN
FQ=quills(FR,1.05,.055,'lock',7,.12)
for s in FQ: s['seg']=4
_hd=W1.hd
def hd(q0):
    q=sym(q0); d=_hd(q0); d=su(d,cone(q,(.09,-.44,.25),(.38,-.20,.33),.055,.075),.04)
    for i in range(4): d=su(d,cone(q,(.03,-1.04+.13*i,.09+.035*i),(.19,-.98+.13*i,.00+.05*i),.030,.022),.035)                    # оскал: складки на носу
    d=su(d,chain(q,[(.08,-1.22,-.16,.035),(.22,-1.02,-.20,.045),(.28,-.72,-.17,.045),(.34,-.38,-.20,.04)],.02),.035); d=su(d,ell(q,(0,-1.27,.03),(.13,.09,.085)),.03)
    d=ss(d,ell(q,(.065,-1.35,.03),(.03,.05,.03)),.015); return su(d,ell(q,(.30,-.02,-.10),(.16,.24,.20)),.06)
W1.hd=hd
def fbody(p0):
    p=sym(p0); d=W1.body(p0); d=flesh(d,p,[(*F_[0],.5),(*F_[1],.36),(*F_[2],.21)],.1); d=flesh(d,p,[(*B_[0],.6),(*B_[1],.42),(*B_[2],.22)],.1)
    for i in range(6): d=su(d,cone(p,(.74,-.30+.24*i,3.15),(.66-.02*i,-.46+.24*i,2.20+.05*i),.06,.045),.09)
    return np.maximum(d,-p0[...,2])
lc=lambda V:(lambda p:np.where((p[:,0]<.55)[:,None],sym(loc(p,0)),sym(loc(p,1))))(sym(V))
cb=grade(W1.cbody,1.35,1.05,1.05); fl=boneflow(BN)
def hot(V,c,r,m,e):
    k=cracks(V*A(1.1,.9,1.0)+.7,5); z=st(.48,.66,noise(V*.9,12))*(V[:,2]<3.9)*(V[:,2]>.4); w=st(.05,.015,k)*z; g=np.exp(-(k/.12)**2)*z; c=mix(c,C(200,30,40),g*.6); c=mix(c,C(255,150,80),w)
    q=lc(V); t=np.exp(-(np.linalg.norm((q-A(0,-.75,-.30))*A(1.4,.7,2.2),axis=1)/.34)**2)*(V[:,1]<-1.5); return mix(c,C(255,96,40),t*.5),r,m,np.clip(e+w*.95+g*.2+t*.25,0,1)
def cfur(V): t=nearest(V,FQ)[1]; return mix(mix(np.broadcast_to(C(40,28,44),V.shape).copy(),C(92,50,72),st(.2,.8,t)),C(214,54,50),st(.72,1.02,t)*.85)
def ctail(V): D=np.stack([np.linalg.norm(V-q,axis=1) for q in TP]); i=D.argmin(0); c=mix(np.broadcast_to(C(88,40,72),V.shape).copy(),C(206,150,130),st(.0,-.7,S.n0[:,2])); return mix(c,C(36,14,38),((i%2)*(S.n0[:,2]>-.2))*.75)
_ey=beye(lambda p:lc(p),(.3,-.42,.12),(.085,.1,.06),(0,-22,24),(0,2),(255,96,50),(150,10,20),1.,slit=.5,pup=.36,look=(.6,-.8,.1))
def pey(V,c,r,m,e): a,b,x,y=_ey(V,c,r,m,e); s=V[:,1]>1; return np.where(s[:,None],C(255,226,90),a),b,x,np.where(s,.9,y)
PARTS=[part('Body',fbody,(-2.4,-3.8,-.02),(2.4,2.7,5.7),.0140,7000,cb,(None,fur(r=.085,amp=.030,flow=fl,ro=.82,tip=.4,var=.3)),post=hot),
 part('Jaws',three(W1.jw),(-2.4,-3.7,3.3),(2.4,-1.6,4.4),.0095,860,(92,68,88),(None,fur(r=.05,amp=.010,flow=const(0,1,-.2))),post=lambda V,c,r,m,e:(lambda q,k:(mix(c,C(150,40,50),k),r-.4*k,m,e))(lc(V),st(-.28,-.24,lc(V)[:,2])*st(.16,.12,lc(V)[:,0]))),
 part('Teeth',three(lambda q: np.minimum(W1.teeth_(q),W1.teethl_(q))),(-2.3,-3.7,3.3),(2.3,-1.9,4.6),.0060,1300,(244,226,184),(None,bone(amp=.002,ks=.6))),
 part('Claws',W1.clw,(-1.4,-2.3,-.02),(1.4,1.6,.4),.0075,760,(92,76,80),(None,horn(lambda V:V[:,2]*2,20,.005,.4))),
 part('Fur',None,(-1.7,-1.6,.8),(1.7,3.2,5.0),.013,0,cfur,(None,strips(FQ,f=14,amp=.026,root=.65,var=.28)),strips=FQ,seg=4),
 part('Serpent',W1.tail,(-.5,2.0,2.4),(.5,4.1,5.1),.0095,1100,ctail,(None,scales(r=.06,amp=.018,flow=lambda V:(lambda i:(lambda T:-T[i]/np.linalg.norm(T[i],axis=1,keepdims=True))(np.gradient(TP,axis=0)))(np.stack([np.linalg.norm(V-q,axis=1) for q in TP]).argmin(0)),ro=.4))),
 part('Irons',W1.irons,(-2.0,-3.0,.3),(2.0,2.4,4.6),.0095,2600,(128,118,128),(None,metal(.38,.8,.010,.6,(130,56,30)))),
 part('Eyes',W1.eyes,(-2.0,-3.2,3.9),(2.0,3.0,5.0),.006,540,(255,70,60),(None,plain(.08)),post=pey),
 part('Embers',W1.embers,(-2.1,-3.5,3.4),(2.1,-2.0,4.4),.0085,240,(255,120,50),(None,glowing(1.,.4)))]
CUTS={'Body':190,'Irons':130}
def DENSE(n,p): return 1+.8*st(-2.0,-2.5,p[:,1])*st(3.3,3.6,p[:,2]) if n=='Body' else np.full(len(p),{'Eyes':1.5,'Teeth':.6,'Claws':.6,'Fur':.6,'Embers':.4,'Irons':.75,'Serpent':.75,'Jaws':.9}[n])
NAME='cerber'; GLOW=('Eyes','Embers')
