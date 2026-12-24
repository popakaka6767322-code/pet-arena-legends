# Владыка пламени: мышцы под толстой шкурой в лавовых трещинах, кожистые крылья с тлеющими краями, кованая броня, пламенный меч
from mon import *
W1=old('demon'); from demon import SH,EL,WR,HA,LG,HC,WS,WW,WT,FG,CL,TL,BL,SW,sv,poly,torso; from anim_demon import B as BN
SCALE=1.7; g=np.random.RandomState(6); FF=[]
for a,b,w,t,n,s,q in FG:
    a,b,n=A(*a),A(*b),A(*n)/np.linalg.norm(n); L=np.linalg.norm(b-a); u=(b-a)/L; x=np.cross(u,n)
    for k in range(2): l=L*(1.05 if k==0 else .66); c=a+x*(k*.12); d=u+x*k*.35+n*k*.3; d/=np.linalg.norm(d); wv=x*g.choice([-1,1])*.10*L; FF.append(strip([c,c+d*l*.35+wv*.8,c+d*l*.7-wv*.7,c+d*l+wv*.3],n+x*k*.5,w*(1. if k==0 else .7),.07,'lock',9))
for s in FF: s['seg']=5
CQ=quills(CL,1.,.035,'band',7)
for s in CQ: s['seg']=5
W1.hand=lambda p,w=0: FAR_(p)   # старые кулаки убраны
HANDS=lambda p0: two(p0,lambda p:talon(p,(2.03,-.33,2.40),(.04,-.40,-1),(-1,-.25,.1),.112,n=4,curl=(14,28,26),wr=.23,flip=-1,claw=2.7),lambda p:grip(p,(2.05,-.48,2.18),(2.02,-.22,2.58),.103,.09,.23,n=4))
HR_=lambda V: st(2.72,2.55,V[:,2])*(np.abs(V[:,0])>1.5)*(V[:,2]>.9)*(V[:,1]<.4)
def fbody(p0):
    p=sym(p0); d=W1.body(p0); a,b=A(*SH),A(*EL); u=b-a; f=A(*WR)-b; q=p-HC
    d=su(d,cone(p,a+u*.30+A(-.02,-.20,0),a+u*.85+A(-.02,-.14,0),.23,.15),.06); d=su(d,cone(p,a+u*.22+A(.12,.20,0),a+u*.85+A(.05,.14,0),.21,.13),.06); d=su(d,cone(p,b+f*.05+A(.14,.02,0),b+f*.65+A(.07,-.02,0),.18,.13),.06)
    d=flesh(d,p,[(*LG[0],.56),(*LG[1],.33),(*LG[2],.21)],.1); d=su(d,cone(p,(.62,.28,4.75),(.80,.32,3.9),.22,.12),.1)
    for i in range(4): d=su(d,cone(p,(.58,-.34+.04*i,4.18-.20*i),(.74,-.06+.02*i,4.32-.22*i),.055,.03),.09)
    d=su(d,cone(p,(.10,-.60,5.0),(1.05,-.16,5.12),.08,.10),.08); d=su(d,chain(p,[(.10,-.66,4.95,.07),(.22,-.62,5.32,.08)],.03),.07)
    d=su(d,chain(q,[(.03,-.60,.22,.07),(.22,-.60,.17,.075),(.44,-.36,.30,.07),(.54,-.10,.40,.05)],.03),.05)                                        # грозные брови
    for i in range(3): d=su(d,cone(q,(.04,-.66+.03*i,.06+.08*i),(.15,-.60+.03*i,.12+.08*i),.030,.022),.03)
    d=su(d,chain(q,[(.10,-.70,-.12,.045),(.24,-.60,-.26,.05),(.30,-.46,-.42,.04)],.03),.04); d=su(d,ell(q,(.30,-.38,-.06),(.15,.12,.09)),.05)          # складка у носа, скула
    z=p[...,2]; leg=chain(p,[(*LG[0],.56),(.74,-.28,2.25,.48),(*LG[1],.33),(.84,.12,1.4,.3),(*LG[2],.21),(*LG[3],.23)],.14); g=chain(p,[(*LG[1],.38),(.84,.12,1.4,.37),(*LG[2],.27)],.1)
    d=np.where((p[...,0]>.25)&(p[...,0]<1.5)&(z>.7)&(z<2.7),np.maximum(d,leg-.05-.35*st(2.4,2.65,z)-.3*st(.95,.75,z)),d); d=np.where((p[...,0]>.3)&(p[...,0]<1.5)&(z>.98)&(z<1.92)&(p[...,1]<.18),np.maximum(d,g+.045),d)   # шип переехал на поножи, нога под ними тоньше
    a,b=HANDS(p0); return np.maximum(np.minimum(su(d,a,.05),b),-z)
def farmor(p0): p=sym(p0); return su(W1.armor(p0),blade(p,(.84,-.80,1.55),(.90,-1.22,2.30),.17,.12,(1,0,0),.012),.06)
fl=boneflow(BN,rev=(),down=0)
def cbody(V): c=mix(np.broadcast_to(C(128,28,26),V.shape).copy(),C(176,54,36),st(.1,.9,S.n0[:,2])*.6); c=mix(c,C(58,14,26),st(.0,-.8,S.n0[:,2])*.7); return mix(c,C(48,16,24),np.maximum(st(2.4,.8,V[:,2]),st(1.6,3.6,V[:,1]))*.7)
def lava(V,c,r,m,e):
    p=sym(V); q=p-HC; k=cracks(V*.95+.35,6); z=st(.48,.68,noise(V*.75,12)+.14*st(3.2,4.6,V[:,2]))*(1-.85*st(.95,.6,np.linalg.norm(q-A(0,-.3,0),axis=1)));   # на лице трещин почти нет: иначе черты не читаются
    w=st(.055,.018,k)*z; g=np.exp(-(k/.13)**2)*z; x,zz=V[:,0],V[:,2]; f=(V[:,1]<-.2)*(np.abs(zz-4.42)<.7)*(np.abs(x)<.6)
    s=np.minimum(np.abs(np.hypot(x,zz-4.42)-.33),stroke(np.abs(x),zz,[(0,3.98,.0,4.90),(0,4.42,.33,4.66),(0,4.2,.26,4.06)])); sg=st(.05,.025,s)*f; gg=np.exp(-(s/.1)**2)*f
    c=mix(c,C(40,12,16),st(.05,-.02,ell(q,(.24,-.52,.06),(.18,.18,.12),(0,-24,20)))*.85); c=mix(c,C(255,80,16),np.clip(g*.6+gg*.6,0,1)); c=mix(c,C(255,190,80),np.maximum(w,sg)); return c,r,m,np.clip(e+np.maximum(w,sg)+.22*np.maximum(g,gg),0,1)
def rib(V): p=sym(V); r=np.minimum.reduce([cone(p,WW,q,.1,.02) for q in WT[:-1]]); return np.minimum(r,cone(p,WS,WW,.22,.15))
WR0=lambda V:np.linalg.norm(sym(V)-A(*WW),axis=1)
def cwing(V): r=rib(V); w=st(.02,.16,r); t=st(1.2,4.4,WR0(V)); return mix(np.broadcast_to(C(58,18,24),V.shape),mix(np.broadcast_to(C(150,34,26),V.shape),C(236,96,30),t*st(.3,.7,noise(V*1.6,7))),w)
def web():
    def shape(w): V=S.V; k,_=cell(V*2.0+noise(V*3,5)[:,None]*.5,3); a=noise(V*9,3); o=lambda p:(lambda q:q/np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-6))(p-np.where(p[:,:1]>0,1,-1)*A(WW[0],0,0)-A(0,WW[1],WW[2])); s=lic(V,o,A(5,5,5),3,n=9,step=.08); return .02*(a-.5)+.035*(s-.5)+.020*st(.07,.0,k),dict(k=k,a=a,s=s)
    def paint(c,x,cv): c=c*(.55+.6*x['s']+.4*(x['a']-.5)+.15)[:,None]; c=mix(c,c*A(.45,.3,.35),st(.08,.0,x['k'])*.8); return wear(c,cv,.5,.4),.6,0,0
    return shape,paint
def pwing(V,c,r,m,e): p=sym(V); t=st(2.6,5.0,WR0(V))*st(.02,.2,rib(V)); k,_=cell(V*2.0+noise(V*3,5)[:,None]*.5,3); return c,r,m,np.clip(e+t*(.28+.5*st(.07,.01,k)),0,1)
def chorn(V):
    q=sym(V)-HC; t=np.linalg.norm(q-A(.34,.02,.36),axis=1); c=mix(np.broadcast_to(C(58,38,42),V.shape).copy(),C(222,190,146),st(.6,2.0,t)*(V[:,2]>5.4)); return np.where(((V[:,2]<5.75)&(V[:,2]>5.0))[:,None],C(240,220,178),c)
def par(V,c,r,m,e):   # раскалённая кромка и золото
    p=sym(V); x,y,z=p.T; k=np.maximum((np.abs(np.abs(z-3.2)-.135)<.036)*(x<1.2)*1.,(np.hypot(x/.32,(z-3.18)/.32)<1.06)*(y<-.55)*(np.abs(z-3.2)<.6)*1.); c=mix(c,C(214,140,56)*(.75+.4*noise(V*12,3))[:,None],k*.95); w=st(.60,.72,noise(V*1.8,5))*st(.05,-.2,S.c0)*.7; return mix(c,C(255,100,30),w),r-.05*k,m*(1-w),e+w*.6
def csw(V): y,z,x=sv(V); b=poly(y,z,BL); c=mix(np.broadcast_to(C(66,52,62),V.shape).copy(),C(236,170,110),st(-.10,-.0,b)*(z>.5)); return mix(c,C(206,138,58),((z<.95)*(z>.25)*(np.abs(y)>.12)+(z<.25)*(np.sin(z*40)>.6))*.9)
def psw(V,c,r,m,e):   # жила в клинке и раскалённая кромка
    y,z,x=sv(V); b=poly(y,z,BL); w=.09*(1-st(3.6,4.6,z)*.8)+.03*np.sin(z*7); f=np.abs(y+.05*np.sin(z*4))-w; k=st(.02,-.02,f)*(z>.7)*(z<4.7); ed=st(-.07,-.01,b)*(z>1.); g=np.exp(-(np.maximum(f,0)/.07)**2)*(z>.6)*(z<4.8); c=mix(c,C(255,96,24),np.clip(g*.6+ed*.8,0,1)); return mix(c,C(255,226,130),np.maximum(k,ed*.4)),r,m*(1-k),np.clip(e+k+ed*.7+g*.2,0,1)
def cfl(V): t=nearest(V,FF)[1]; return mix(mix(mix(np.broadcast_to(C(255,246,180),V.shape).copy(),C(255,186,50),st(0,.28,t)),C(255,92,20),st(.25,.62,t)),C(190,24,20),st(.62,1.02,t))
def ccl(V): return mix(np.broadcast_to(C(74,34,52),V.shape).copy(),C(24,12,24),st(.3,1,nearest(V,CQ)[1]))
def pcl(V,c,r,m,e): d,t,x,i=nearest(V,CQ); g=np.maximum(st(.80,.86,np.abs(x)),st(.035,.02,np.abs(t-.84))); c=mix(c,C(236,150,56)*(.75+.4*noise(V*30,3))[:,None],g); b=st(.93,1.,t+.10*(noise(V*9,4)-.5)); return mix(c,C(255,120,36),b),r-.3*g,m+.5*g,e+b*.8
PARTS=[part('Body',fbody,(-2.5,-1.8,-.02),(2.5,4.7,6.6),.0150,7300,cbody,(None,hide(5.5,.022,.55,1.6,kd=.7)),(HR_,hide(17,.007,.5,kd=.6)),post=then(lava,clawpaint(HANDS,(66,46,50),(18,12,18)))),
 part('JawBone',lambda p0:W1.jaw(sym(p0)),(-.5,-1.6,4.65),(.5,-.5,5.6),.0085,340,(122,34,30),(None,hide(9,.010,.55))),
 part('Horns',W1.horns,(-1.8,-1.4,-.02),(1.8,5.0,7.9),.0130,1700,chorn,(None,horn(lambda V:np.linalg.norm(sym(V)-HC-A(.34,.02,.36),axis=1)*.5,24,.024,.4))),
 part('Wings',W1.wings,(-5.6,.3,2.4),(5.6,2.5,7.9),.0165,2800,cwing,(None,web()),post=pwing),
 part('Armor',farmor,(-2.8,-1.35,.9),(2.8,1.0,6.6),.0125,3000,(84,74,88),(None,metal(.36,.8,.014,.55,(120,50,28))),post=par),
 part('Cloth',None,(-.9,-1.1,1.0),(.9,1.3,3.3),.011,0,ccl,(None,strips(CQ,f=5,amp=.03,ro=.85,root=.95,var=.1,tip=.05,kd=.5)),post=pcl,strips=CQ),
 part('Sword',W1.sword,(-2.4,-1.5,1.0),(-1.7,.5,7.4),.0105,900,csw,(None,metal(.3,.85,.010,.3)),post=psw),
 part('Flames',None,(-2.5,-1.7,2.8),(1.1,1.6,7.8),.012,0,cfl,(None,strips(FF,f=9,amp=.03,ro=.6,root=1.0,var=.12,tip=0,kd=.0)),post=lambda V,c,r,m,e:(c,r,m,np.clip(.95-.45*nearest(V,FF)[1],0,1)),strips=FF,seg=5),
 part('Eyes',W1.eyes,(-.45,-1.4,5.7),(.45,-1.1,5.95),.005,150,(255,232,120),(None,glowing(1.,.2)))]
CUTS={'Body':180,'Wings':130,'Armor':130}
def DENSE(n,p): return 1+.8*st(5.2,5.4,p[:,2]) if n=='Body' else np.full(len(p),{'Wings':.55,'Flames':.4,'Eyes':1.,'Horns':.7,'Cloth':.75,'Armor':.75,'JawBone':1.4,'Sword':.8}[n])
NAME='demon'; GLOW=('Flames','Eyes')
