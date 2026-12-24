# Крылатый страж: белые латы с золотой каймой, шлем с крыльями, синяя накидка с солнцем, четыре ряда перьев
from mon import *
W1=old('angel'); from angel import SH,EL,WR,LG,SW,ARM,FE,HC
HP,KN,AN=LG[0],LG[1],LG[3]; BK=dict(r=1.42,male=1.,waist=.92,arm=1.05,leg=1.1)
def bod(p,only): return body(p,SH,EL,WR,HP,KN,(.45,.04,.42),(0,.02,4.5),only=only,**BK)
def helm(p): return W1.helm(p)
WG=mirror([strip([HC+A(.40,-.12,.10-.05*i),HC+A(.52,.10+.03*i,.36-.12*i),HC+A(.56-.02*i,.42+.02*i,.82-.24*i)],(1,-.35,.1),.105,.03,'feather',10) for i in range(3)])
def plates(p):   # возвращает листы и золотую кайму
    x,y,z=p[...,0],p[...,1],p[...,2]; T=bod(p,'t'); P=[]; R_=[]
    def put(d,r,**k): P.append(np.maximum(d-k.get('off',.045),r)); R_.append(rimof(d,r,**k))
    rg=np.maximum(np.maximum(z-4.50+.18*np.exp(-(x/.22)**2)*(y<0),3.42-.22*np.exp(-(x/.2)**2)*(y<0)-z),x-.74+.25*np.abs(z-4.0)**2); put(T-.03*np.exp(-(x/.07)**2)*(y<0),rg*.8,off=.06,rim=.03,rw=.03)
    P.append(np.maximum(lames(T,z,2.72,3.44,4,.045,.035,1),x-.72)); 
    a=bod(p,'a'); u=along_(p,SH,EL); P.append(lames(a,u,.42,.86,3,.03,.03,1,.8)); v=along_(p,EL,WR); put(a-.05*st(.35,.1,v),np.maximum(.10-v,v-1.02)*.75,off=.04,rim=.022,rw=.03)
    e=ell(p,(1.21,.27,3.40),(.17,.18,.2)); P.append(su(e,cone(p,(1.24,.36,3.42),(1.34,.66,3.52),.10,.012),.06)); R_.append(np.maximum(np.abs(e)-.02,np.abs((p-A(1.21,.27,3.40))@A(.2,-.9,0)-.0)-.03))
    l=bod(p,'l'); w=along_(p,HP,KN); put(l,np.maximum(.16-w,w-.84)*.95,off=.05); g=along_(p,KN,(.45,.04,.42)); put(l,np.maximum(.17-g-.10*np.exp(-((x-.43)/.08)**2)*(y<0),g-.93)*1.1,off=.045)
    k=su(ell(p,(.42,-.26,1.66),(.19,.15,.22)),cone(p,(.42,-.36,1.68),(.42,-.52,1.86),.07,.012),.05); P.append(k); R_.append(np.maximum(np.abs(ell(p,(.42,-.26,1.66),(.19,.15,.22)))-.022,np.abs(y+.27)-.03))
    f=foot(p,(.45,.04,.3),(.02,-.62),1.35); fy=-y; P.append(np.maximum(lames(f,fy,-.3,.66,6,.02,.03,-1),-z)); return np.minimum.reduce(P),np.minimum.reduce(R_)
HANDS=lambda p0: two(p0,lambda p:talon(p,(1.35,-.30,2.46),(.02,-.45,-1),(-1,-.3,.0),.058,n=4,curl=(30,46,36),spread=6,wr=.10,flip=-1,claw=0),lambda p:grip(p,(1.37,-.42,2.36),(1.35,-.24,2.56),.060,.06,.10,n=4,claw=False))
def gaunt(p0): return HANDS(p0)[0]
def fbody(p0):
    p=sym(p0); a,b=plates(p); d=np.minimum(bod(p,'tal')-.0,np.minimum(a,b)); d=su(d,helm(p),.02); d=np.minimum(d,ribbons(p,WG,0)); return np.minimum(d,gaunt(p0))
def cbody(V):
    p=sym(V); a,b=plates(p); c=np.broadcast_to(C(222,226,238),V.shape).copy(); un=np.minimum(np.minimum(a,b),np.minimum(helm(p),np.minimum(gaunt(V),ribbons(p,WG,0)))); return mix(c,C(40,48,88),st(.012,.03,un))
def pbody(V,c,r,m,e):
    p=sym(V); x,y,z=p.T; a,b=plates(p); wg=ribbons(p,WG,0); q=p-HC; vis=np.maximum(np.abs(np.abs(q[:,2]-.06-.18*q[:,0])-.075)-.02,np.maximum(q[:,1]+.16,q[:,0]-.38)); crest=np.maximum(np.abs(q[:,0])-.055,helm(p)-.012)
    g=np.maximum.reduce([st(.010,.0,b),st(.012,.0,wg),st(.012,.0,vis),st(.01,.0,crest)*(z>4.8)*(q[:,2]>.12)])
    ph=np.arctan2(x,-y); fil=st(.10,.05,np.abs(np.sin(ph*7+2.2*np.sin(z*8))))*(z>3.5)*(z<4.42)*(x<.6)*(y<0)*.8*st(.02,.0,a); g=np.maximum(g,fil)
    n=noise(V*A(9,9,9),4); un=st(.012,.03,np.minimum.reduce([a,b,helm(p),gaunt(V),wg])); c=mix(c,C(236,182,82)*(.8+.4*n)[:,None],g); r=r+(.28-r)*g; m=m+(.85-m)*g
    ch=.62+.38*np.abs(np.sin(V[:,0]*62)*np.sin(V[:,2]*62)); c=c*(1-un+un*ch)[:,None]; sl=st(.02,.0,np.maximum(np.abs(q[:,2]-.06-.18*q[:,0])-.05,np.maximum(q[:,1]+.2,q[:,0]-.34)))*(z>4.8); return mix(c,C(16,18,34),sl),r+(.8-r)*np.maximum(un,sl),m*(1-un)*(1-sl),e
def armor(p0):   # золотые наплечники, ворот, пояс
    p=sym(p0); x,y,z=p.reshape(-1,3).T.reshape(3,*p.shape[:-1]); d=np.full(x.shape,9.)
    for i,(cx,cz,r) in enumerate(((.98,4.56,.47),(1.08,4.34,.45),(1.16,4.11,.41))):
        c=(cx,.05,cz); s=ell(p,c,(r,r*.98,.33),(0,28+10*i,0)); cutz=cz-.05-z+.5*(x-cx); d=np.minimum(d,np.maximum(np.maximum(s,-s-.06),cutz)); d=su(d,np.maximum(np.abs(s+.0)-.028,np.abs(cutz+.035)-.035),.01)
    for k,(a,b,w) in enumerate((((1.02,-.02,4.80),(1.62,.10,5.42),.17),((1.0,.12,4.80),(1.50,.36,5.52),.15),((.98,.24,4.78),(1.36,.58,5.48),.13))): d=np.minimum(d,ribbons(p,[strip([a,(A(*a)+A(*b))/2+A(.10,0,0),b],(.45,-1,0),w,.03,'feather',9)],0))
    T=bod(p,'t'); d=np.minimum(d,np.maximum(np.abs(T-.10)-.05,np.abs(z-3.0)-.12)); d=su(d,np.maximum(np.maximum(np.hypot(x,z-3.0)-.20,np.abs(y+.62)-.07),-9),.02); return np.minimum(d,np.maximum(np.abs(np.hypot(x/1.05,(y-.0)/.95)-.36+.05*st(4.4,4.8,z))-.035,np.abs(z-4.60-.30*np.abs(y)*(y>0))-.13))
def parm(V,c,r,m,e):
    p=sym(V); q=np.sin(p[:,0]*26+3*np.sin(p[:,2]*17))*np.sin(p[:,1]*26+p[:,2]*9); k=st(.80,.93,np.abs(q)); return mix(c,c*A(.42,.30,.32),k*.6),r+.2*k,m,e
TB=[strip([A(0,-.52,3.0),A(0,-.76,2.2),A(0,-.86,1.05)],(0,-1,.1),.30,.035,'band',12),strip([A(0,.52,3.0),A(0,.80,2.2),A(0,1.08,.95)],(0,1,.1),.36,.035,'band',12)]+mirror([strip([A(.42,-.36,2.98),A(.60,-.58,2.3),A(.64,-.68,1.55)],(.6,-1,.1),.20,.03,'band',10),strip([A(.46,.36,2.98),A(.68,.60,2.3),A(.76,.76,1.45)],(.6,1,.1),.22,.03,'band',10),strip([A(.58,.0,2.98),A(.86,.02,2.3),A(.92,.04,1.6)],(1,0,.1),.22,.03,'band',10)])
def ptab(V,c,r,m,e):
    d,t,x,i=nearest(V,TB); b=np.maximum(st(.80,.86,np.abs(x))*st(.985,.96,np.abs(x)),st(.90,.92,t)*st(.985,.965,t)); s=np.hypot(V[:,0],V[:,2]-2.25); a=np.arctan2(V[:,0],V[:,2]-2.25); sun=np.maximum(st(.012,.0,np.abs(s-.085)-.018),st(.02,.0,s-.17-.05*np.cos(a*8))*st(.11,.13,s)*(np.cos(a*8)>.0))*(i<2); k=np.maximum(b,sun); return mix(c,C(244,196,96)*(.8+.3*noise(V*40,3))[:,None],k),r-.25*k,m+.45*k,e
def cw(t,i,x): c=mix(np.broadcast_to(C(252,248,240),t.shape+(3,)).copy(),C(214,220,240),st(.05,.6,t)); return mix(c,C(240,178,92),st(.70,1.,t)*(i<27)+st(.80,1.,t)*(i>=27)*.5)
PARTS=[part('Body',fbody,(-1.72,-.98,-.02),(1.72,.8,6.3),.0095,5600,cbody,(None,metal(.3,.6,.005,.05,(110,104,120))),post=pbody),
 part('Armor',armor,(-1.95,-.9,2.7),(1.95,.85,5.65),.0095,2300,(236,178,76),(None,metal(.28,.85,.006,.15,(110,52,40))),post=parm),
 part('Tabard',None,(-1.2,-1.0,.9),(1.2,1.2,3.1),.0095,0,(38,78,164),(None,cloth(.045,DOWN,150,.8)),post=ptab,strips=TB,seg=5),
 *wing2(FE,[(*ARM[0],.19),(*ARM[1],.18),(*ARM[2],.08)],420,.0145,(.1,.0,1.2),(5.2,2.4,9.2),cw,(1,.2,.2),em=.14),
 part('Hilt',W1.hilt,(-1.6,-1.25,1.6),(-1.15,.45,3.2),.006,420,(238,184,84),(None,metal(.28,.85,.004,.15,(110,52,40))),(lambda V:st(.36,.33,np.abs(V[:,2]-SW[2]+.05))*st(.12,.1,np.abs(V[:,1]-SW[1])),leather(30,.004,.6)),post=lambda V,c,r,m,e:(lambda k:(mix(c,C(60,70,130),k*.8),r,m*(1-k),e))(st(.36,.33,np.abs(V[:,2]-SW[2]+.05))*st(.12,.1,np.abs(V[:,1]-SW[1])))),
 part('Blade',W1.bladef,(-1.5,-.7,2.7),(-1.25,-.15,6.2),.007,200,lambda V:mix(np.broadcast_to(C(255,250,214),V.shape).copy(),C(255,198,84),st(.02,.0,np.abs(np.abs(V[:,1]-SW[1])-.075))*.9+st(.05,.2,np.abs(V[:,1]-SW[1]))*.3),(None,glowing(.85,.15))),
 part('Halo',W1.halo,(-1.25,.0,4.5),(1.25,.9,7.0),.0095,620,(255,214,110),(None,glowing(.8,.25))),
 part('Eyes',W1.glow,(-.4,-.7,3.9),(.4,-.1,5.6),.007,200,(130,226,255),(None,glowing(.9,.1)))]
CUTS={'Body':120,'WingL':60,'WingR':60,'Armor':90}
def DENSE(n,p): return 1+.5*st(4.7,4.9,p[:,2]) if n=='Body' else np.full(len(p),{'WingL':.42,'WingR':.42,'Tabard':.7,'Halo':.35,'Blade':.4,'Hilt':.8,'Eyes':1.}.get(n,.85))
NAME='angel'; GLOW=('Blade','Halo','Eyes')
