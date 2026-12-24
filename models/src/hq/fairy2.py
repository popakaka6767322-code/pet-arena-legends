# Фея-стражница: тело стройнее, крылья ночного мотылька с жилками, доспех из лепестков, пушистый воротник
from human import *
W1=old('fairy'); from fairy import SH,EL,WR,SP,wuv,poly2,U1,U2
HC,U=A(0,-.08,4.62),.475; hq=lambda p:(p-HC)/U; KN,AN,HP=(.26,-.1,1.42),(.27,.14,.5),(.2,.05,2.35)
def bare(p): return body(p,SH,EL,WR,HP,KN,AN,(0,.02,3.98),r=.86,waist=.92,bust=.78,arm=.95,leg=1.)
def toes(p): return su(cone(p,(.27,.14,.5),(.28,.05,.30),.068,.075),cone(p,(.28,.05,.30),(.29,-.17,.08),.075,.035),.05)
def fbody(p0): p=sym(p0); d=su(bare(p),face(hq(p),ear='elf',smile=.7,jaw=.95,thin=.4,up=.084)*U,.045); d=su(d,fist(p,WR,(.95,-.46,2.44),.45,.07),.03); return su(d,toes(p),.05)
def suit(p0):
    p=sym(p0); x,y,z=p[...,0],p[...,1],p[...,2]; t=bare(p); top=3.68-.09*np.exp(-(x/.07)**2)-.2*st(0,.3,y)+.04*np.cos((x-.18)*10)*(y<0); a=np.where(x<.5,t,9)
    d=np.maximum(a-.036,np.maximum(z-top,2.35-z)*.8); d=su(d,np.maximum(np.abs(a-.042)-.02,np.abs(z-top+.015)-.024),.012); r=.5+.5*np.cos(np.arctan2(x,-y)*8); d=d-.012*r*(z<3.2)*(z>2.6)*(x<.5)
    d=np.minimum(d,np.maximum(np.abs(a-.055)-.03,np.abs(z-2.58)-.05)); leg=np.minimum(np.where(z<1.8,t,9),toes(p)); cu=1.40+.32*np.exp(-(((x-.27)/.09)**2))*st(.1,-.1,y); g=np.maximum(leg-.032-.02*st(cu-.09,cu-.05,z),z-cu); d=np.minimum(d,g)
    f=A(*WR)-A(*EL); u=((p-A(*EL))@f)/(f@f); d=np.minimum(d,np.maximum(np.where(x>.55,t,9)-.028-.02*st(.32,.2,u),np.maximum(.12-u,u-.98)*.5)); return d
RF=mirror([LV([A(sin(a)*.17,-cos(a)*.16+.02,4.06+.06*j-.03*cos(a)),A(sin(a)*(.36-.05*j),-cos(a)*(.33-.05*j)+.02,4.09+.07*j-.05*cos(a)),A(sin(a)*(.50-.06*j),-cos(a)*(.46-.06*j)+.02,3.92+.10*j-.08*cos(a))],(sin(a)*.6,-cos(a)*.6,1),.095,.03,'feather') for j in (0,1) for a in np.radians(np.arange(8)*22.5+8+11*j) if a<3.14])
ruff_=lambda V:nearest(V,RF)[0]
PL=skirt(((8,2.46,(.33,.29),1.02,.20,0),(8,2.50,(.35,.31),.70,.18,.5),(7,2.54,(.36,.33),.42,.15,.2)),flare=.42,front=.2,seed=5)
for i in range(4): PL.append(LV([(.30+.03*i,.02,3.99-.07*i),(.58+.05*i,-.01*i,4.03-.10*i),(.84+.07*i,-.03*i,3.80-.2*i)],(.35,0,1),.18-.012*i,.028))
for i in range(2): PL.append(LV([(.27,-.10+.02*i,1.28-.1*i),(.27+.02*i,-.32,1.6-.15*i),(.27+.05*i,-.30,2.0-.28*i)],(.3*i,-1,.2),.13,.026)); PL.append(LV([(.87,-.12-.08*i,2.66),(.99,-.02-.1*i,2.95),(1.04+.05*i,.18-.12*i,3.3-.12*i)],(1,-.3,0),.13,.024))
PL=mirror(PL)
H=lambda v: HC+A(*v)*U; K=onskull
HR=long_hair(H,5,L=(-.50,-1.15,-1.8),spread=1.15,back=1.05)
for i in range(4): HR.append(strip([H(K(4,52+7*i,.05+.03*i)),H(K(26,46+6*i,.09+.03*i)),H(K(56+8*i,16-6*i,.10)),H((.74+.02*i,-.30+.12*i,-.42)),H((.72+.03*i,-.42+.12*i,-1.0-.1*i)),H((.82+.03*i,-.45+.1*i,-1.35-.15*i))],(.75,-.75,.2),.10-.01*i,.045,'lock',18))
HR=mirror(HR)
def fhair(p0): p=sym(p0); q=hq(p); return cap(q,lambda x:.55*np.clip(x-.45,0,1),.03)*U
def tiara(p0):
    p=sym(p0); q=hq(p); d=chain(q,[(*c,.03) for c in spline([(0,-.72,.52),(.32,-.68,.62),(.62,-.40,.60),(.78,.05,.46)],12)],.01)*U
    for a,b,w in (((0,-.72,.52),(0,-.86,1.32),.10),((.20,-.71,.58),(.27,-.84,1.12),.075),((.38,-.62,.62),(.52,-.74,.98),.06)): d=su(d,ribbons(p,[strip([H(a),(H(a)+H(b))/2-A(0,.02,0),H(b)],(a[0],-1,.2),w*U,.016,'leaf',7)],0),.01)
    return np.minimum(d,chain(p,[(*c,.017-.006*i/12) for i,c in enumerate(spline([(.10,-.36,5.02),(.17,-.54,5.36),(.30,-.76,5.56),(.36,-.86,5.60)],13))],.01))
def fwings(p0):   # пластины с жилками и бахромчатым краем
    x,z,n=wuv(sym(p0)); n=n-.12*np.sin(np.clip(x,0,3)*.9); t=np.arctan2(z,x); r=np.hypot(x,z); e=.05*np.sin(t*46)*st(.8,1.6,r); a=np.minimum(poly2(x,z,U1),poly2(x,z,U2))+e; v=.012*np.maximum(0,1-np.abs(((t*5.5)%1)-.5)*r*1.1/.05)*st(.3,.6,r); q=np.stack([x,z,n],-1)
    d=np.maximum(a,np.abs(n+.02*(poly2(x,z,U2)<poly2(x,z,U1)))-.016-v)*.9; return np.minimum(d,np.minimum(cone(q,(0,0,0),(2.3,1.8,0),.06,.022),cone(q,(0,0,0),(1.6,-1.3,0),.05,.02)))
def wingdet(w): x,z,n=wuv(S.p); r=np.hypot(x,z); t=np.arctan2(z,x); a=noise(np.stack([t*34,r*3,n*0],-1),3); return .006*(a-.5),dict(a=a,r=r)
def wingpaint(c,x,cv): c=c*(.72+.5*x['a'])[:,None]; return wear(c,cv,.4,.5),.62,0,.10*st(.2,1.2,x['r'])
def cskin(V): p=sym(V); c=np.broadcast_to(C(244,202,184),V.shape).copy(); return mix(c,C(96,74,150),dressed(V))
def dressed(V): p=sym(V); return st(3.74,3.70,V[:,2])*st(.52,.48,p[:,0])*1.+st(2.6,2.54,V[:,2])*(p[:,0]<.6)*st(.48,.52,p[:,0])
D_=dress(lambda V:hq(sym(V)))
def pbody(V,c,r,m,e):
    c,r=D_(V,c,r,lip=(216,92,120),shadow=(168,90,150),brow=(196,140,96),blush=(246,130,140),kb=.5,smile=.7,up=.084); q=hq(sym(V)); s=np.minimum.reduce([ell(q,(.42-.05*i,-.60+.02*i,-.20-.10*i),(.018,.05,.018)) for i in range(3)]+[ell(q,(0,-.74,.36),(.025,.06,.045))]); g=st(.01,-.004,s); return mix(c,C(255,226,130),g),r-.3*g,m,e+.7*g
def goldwork(V,c,r,m,e):
    q=noise(V*A(9,9,9),4); z=V[:,2]; fil=np.abs(np.sin(np.arctan2(sym(V)[:,0],-V[:,1])*8+3*np.sin(z*9)))<.14; k=(z>2.62)*(z<3.62)*fil*(sym(V)[:,0]<.5); return mix(c,C(120,58,96),k*.75),r+.2*k,m*(1-.8*k),e
def psuit(V,c,r,m,e): k=st(.012,.0,ruff_(V)); a,b,d,_=goldwork(V,c,r,m,e); t=nearest(V,RF)[1]; q=mix(np.broadcast_to(C(255,246,236),V.shape).copy(),C(255,150,186),st(.45,1,t)); l=c@A(.4,.4,.2); return mix(a,q*np.clip(.45+.75*l/.62,0,1.05)[:,None],k),b+(.85-b)*k,d*(1-k),e
def cspear(V): z=(V-SP)[:,2]; return mix(np.broadcast_to(C(242,206,124),V.shape).copy(),C(116,66,96),((z>-1.6)&(z<1.9))*(np.abs(z)>.32)*.97)
def pspear(V,c,r,m,e): z=(V-SP)[:,2]; t=np.arctan2(V[:,1]-SP[1],V[:,0]-SP[0]); g=((z>-1.6)&(z<1.9))*(np.abs(np.mod(z*2.2+t/6.283,1)-.5)<.09); w=np.maximum(g,1-((z>-1.6)&(z<1.9))*1.); return mix(c,C(244,208,120),g),r*(1-w)+.28*w,.8*w,e
fw=grade(W1.cwing,1.45,.95,1.25)
PARTS=[part('Body',fbody,(-1.25,-.78,-.02),(1.25,.62,5.2),.0082,3900,cskin,(None,skin(kw=.08,ro=.45)),(dressed,cloth(.01)),post=pbody),
 part('Petals',None,(-1.35,-1.1,1.1),(1.35,1.1,4.3),.0085,2700,leafc(PL,(255,196,84),(255,104,84),(214,36,128),.3),(None,strips(PL,kind='leaf',f=30,amp=.008,ro=.55,root=.85,var=.25)),strips=PL),
 part('Suit',suit,(-1.1,-.75,-.02),(1.1,.6,4.25),.008,2100,(236,176,84),(None,metal(.32,.75,.004,.12,(120,50,40))),(lambda V:st(.012,.0,ruff_(V)),strips(RF,kind='feather',f=40,amp=.005,ro=.85,root=.8,var=.1)),post=psuit,strips=RF),
 part('Hair',fhair,(-.75,-.65,3.4),(.75,.72,5.3),.0068,260,lambda V:mix(np.broadcast_to(C(255,226,164),V.shape).copy(),C(244,96,140),st(4.4,3.7,V[:,2])*.9),(None,strips(HR,f=15,amp=.012,ro=.4,root=.85,var=.22)),strips=HR,seg=8),
 part('Crown',tiara,(-.6,-1.0,4.75),(.6,.3,5.75),.0048,520,(252,206,106),(None,metal(.24,.8,.002,.05))),
 part('Wings',fwings,(-2.75,.15,1.0),(2.75,1.9,5.7),.0125,2400,fw,(None,(wingdet,wingpaint))),part('Spots',W1.spots,(-2.4,.4,2.2),(2.4,1.8,5.3),.008,500,(255,232,150),(None,glowing(.75,.4))),
 part('Spear',W1.spear,(-1.4,-.65,.3),(-.55,-.25,5.35),.0065,640,cspear,(None,plain(.5,g=.004)),post=pspear),part('Crystal',W1.crystal,(-1.3,-1.0,2.4),(.5,-.25,5.9),.006,260,lambda V:mix(np.broadcast_to(C(255,206,96),V.shape).copy(),C(255,250,214),noise(V*7,3)),(None,glowing(.8,.1)),flat=True),
 EYES(HC,U,iris=(196,120,255),ring=(66,24,120),r=.105)]
AOK=.32
CUTS={'Body':120,'Suit':110,'Petals':170,'Hair':100,'Wings':60}
def DENSE(n,p):
    if n=='Body': return 1+1.2*st(4.05,4.2,p[:,2])*st(.25,.05,p[:,1])
    return np.full(len(p),{'Eyes':2.2,'Wings':.52,'Petals':.7,'Spots':.4,'Crown':1.,'Spear':.8}.get(n,.85))
NAME='fairy'; GLOW=('Spots','Crystal','Eyes')
