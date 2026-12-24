# Гарпия: лицо девы, тело в перьях грозовых цветов, крылья вместо рук, хищные лапы в чешуе
from human import *
W1=old('harpy'); from harpy import HC,LG,DN,TL,HR as HR0,FE,storm; from phoenix import ARM
U=.46; H_=HC+A(0,-.03,.045); hq=lambda p:(p-H_)/U; SH=(.60,.06,4.44); TH=[(*LG[0],.33),(.37,-.24,2.36,.30),(*LG[1],.15)]
def trunk(p): return body(p,SH,ARM[1],ARM[2],LG[0],LG[1],LG[2],(0,.0,4.56),r=1.05,bust=.72,waist=.98,only='t')
def fbody(p0):
    p=sym(p0); d=su(trunk(p),face(hq(p),jaw=.95,thin=.5,nose=1.25,smile=-.15,tilt=.26)*U,.05); d=su(d,cone(p,(0,.09,4.55),(0,.0,5.30),.155,.135),.07); d=su(d,cone(p,(.25,.03,4.40),ARM[0],.17,.20),.1); d=su(d,chain(p,[(*ARM[0],.21),(*ARM[1],.15),(*ARM[2],.08)],.1),.08); return su(d,chain(p,TH,.12),.14)
def cskin(V): p=sym(V); c=np.broadcast_to(C(232,206,216),V.shape).copy(); return mix(c,C(78,82,150),feath(V))
def feath(V): p=sym(V); q=hq(p); return np.maximum(st(4.80,4.70,V[:,2]+.25*V[:,1]*(V[:,1]<0)),np.maximum(st(.62,.74,q[:,0]+.35*q[:,1])*(q[:,2]>-1.2),st(.45,.6,q[:,1])*(V[:,2]>4.6))*1.)
def bflow(p): v=np.stack([.5*np.sign(p[:,0])*(np.abs(p[:,0])>.5),.15+0*p[:,0],-1+0*p[:,0]],1); return v/np.linalg.norm(v,axis=1,keepdims=True)
D_=dress(lambda V:hq(sym(V)))
def pbody(V,c,r,m,e):
    f=feath(V); a,b=D_(V,c,r,lip=(120,50,110),shadow=(60,50,130),brow=(60,54,120),blush=(200,110,170),kb=.4,kl=.9,smile=-.15,tilt=.26); c=mix(a,c,f); r=b+(r-b)*f; q=hq(sym(V))
    k=np.minimum.reduce([cone(q,(.33,-.66,-.12),(.44,-.50,-.52),.035,.004),cone(q,(.20,-.72,-.16),(.26,-.66,-.40),.02,.004),cone(q,(0,-.76,.26),(0,-.70,.62),.04,.006),cone(q,(.10,-.76,.34),(.16,-.70,.58),.022,.004)]); return mix(c,C(60,120,200),st(.012,-.006,k)*(1-f)),r,m,e
def q3(L,**k):
    o=quills(L,**k)
    for s in o: s['seg']=4
    return o
DQ=q3(DN,k=1.,T=.02,tilt=.12); TQ=quills(TL,k=.95,T=.022,tilt=.1); HQ=quills(HR0,k=.92,T=.022,tilt=.15)
def cw(t,i,x): return storm(st(.0,1.02,t))*(.82+.25*((i%3)/2.))[...,None]
def fe(Q,off=.0,s=1.): return lambda V:storm(np.clip(off+s*nearest(V,Q)[1],0,1))
def ctal(V): p=sym(V); return mix(np.broadcast_to(C(232,176,84),V.shape).copy(),C(120,70,60),st(1.4,2.0,V[:,2])*.6)
def pcl(V,c,r,m,e): k=st(.012,.0,birdclaws(sym(V),LG[2])); return mix(c,C(40,32,52),k),r+(.22-r)*k,m,e
PARTS=[part('Body',fbody,(-2.6,-1.0,1.7),(2.6,.8,6.0),.0095,3300,cskin,(None,skin(kw=.12)),(feath,feather(r=.085,amp=.035,flow=bflow)),post=pbody),
 part('Talons',lambda p0:np.minimum(birdleg(sym(p0),LG[1],LG[2]),birdclaws(sym(p0),LG[2])),(-1.0,-.95,.4),(1.0,.8,2.2),.0075,1500,ctal,(None,scales(r=.045,amp=.012,flow=const(0,-.4,-1))),post=pcl),
 *wing2(FE,[(*ARM[0],.23),(*ARM[1],.17),(*ARM[2],.08)],380,.0135,(.2,-.7,1.9),(5.4,1.6,6.7),cw,(1,.1,.1)),
 part('Down',None,(-1,-1,1.6),(1,.9,4.9),.011,0,fe(DQ,.05,.95),(None,strips(DQ,kind='feather',f=46,amp=.007,root=.8,var=.2)),strips=DQ),
 part('Tail',None,(-1.6,.2,.8),(1.6,1.8,3.1),.012,0,fe(TQ),(None,strips(TQ,kind='feather',f=46,amp=.007,root=.8,var=.2)),strips=TQ),
 part('Hair',lambda p0:cap(hq(sym(p0)),lambda x:.4*np.clip(x-.45,0,1),.03)*U,(-1.0,-.7,4.0),(1.0,1.2,7.0),.009,260,lambda V:storm(np.clip(.0+.95*nearest(V,HQ)[1],0,1))*A(.9,.8,1.05),(None,feather(r=.07,amp=.03)),(lambda V:st(.012,.0,nearest(V,HQ)[0]),strips(HQ,kind='feather',f=40,amp=.007,root=.75,var=.2)),strips=HQ),
 part('Gold',W1.gold,(-.7,-.9,1.3),(.7,.5,6.3),.007,900,(240,186,84),(None,metal(.26,.85,.004,.12,(110,52,40)))),
 part('Gems',W1.gems,(-.2,-.9,4.3),(.2,-.3,6.1),.005,130,(110,240,255),(None,glowing(.8,.1))),
 EYES(H_,U,iris=(130,250,240),ring=(24,70,120),glow=.8,r=.105)]
CUTS={'Body':130,'Talons':80}
def DENSE(n,p): return 1+1.1*st(4.85,5.0,p[:,2])*st(.2,.0,p[:,1]) if n=='Body' else np.full(len(p),{'Eyes':2.2,'WingL':.5,'WingR':.5,'Down':.7,'Tail':.6,'Hair':.75,'Gems':.8}.get(n,.85))
NAME='harpy'; GLOW=('Gems','Eyes')
