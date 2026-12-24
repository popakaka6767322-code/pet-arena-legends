# Мороз-воевода: шуба с вышитыми снежинками, пышный мех, борода с инеем, шапка с ледяным венцом, посох-снежинка
from mon import *
W1=old('frost'); from frost import SH,EL,WR,HA,LG,HC,FR,BD,MU,HB,ST
SCALE=1.1; U=.505; H_=A(0,-.27,5.33); hq=lambda p:(p-H_)/U; FK=dict(up=.066,tilt=.10,lo=.05)
ICEF=lambda q: ogre(q,1.5,None,.95)
HANDS=lambda p0: two(p0,lambda p:talon(p,(1.43,-.36,2.84),(.02,-.55,-1),(-1,-.35,.1),.078,n=3,curl=(18,32,26),wr=.13,flip=-1),lambda p:grip(p,(1.44,-.58,2.7),WR,.080,.075,.14,n=4))
HR_=lambda V: (np.abs(V[:,0])>1.05)*st(3.12,3.02,V[:,2])*(V[:,2]>1.6)
def fbody(p0):
    p=sym(p0); fa,fb=ICEF(hq(p)); d=np.minimum(su(W1.torso(p),fa*U,.08),fb*U); d=su(d,chain(p,[(*SH,.3),(*EL,.22),(*WR,.17)],.1),.1); a,b=HANDS(p0); d=np.minimum(su(d,a,.05),b)
    l=su(chain(p,[(*LG[0],.34),(*LG[1],.25),(.43,.02,1.1,.27),(.45,.08,.45,.21)],.12),foot(p,(.45,.08,.45),(.04,-.66),1.6),.1); z=p[...,2]; l=l-.03*st(1.42,1.36,z); l=su(l,np.maximum(np.abs(l)-.03,np.abs(z-1.38+.12*np.cos(np.arctan2(p[...,0]-.43,-p[...,1])*1))-.05),.02); return np.maximum(su(d,l,.12),-p0[...,2])
cb0=grade(W1.cbody,1.25,1.,1.1)
def cbody(V): c=cb0(V); q=hq(sym(V)); return mix(c,np.broadcast_to(C(92,144,200),V.shape),st(-1.3,-1.1,q[:,2])*(np.abs(V[:,0])<.7))
def pbody(V,c,r,m,e):
    p=sym(V); q=hq(p); h=st(-1.1,-.95,q[:,2])*(p[:,0]<.7); ic=mix(np.broadcast_to(C(74,124,186),V.shape),C(164,214,240),st(-.2,.9,S.n0[:,2])*.8+st(.55,.75,noise(V*5,4))*.4); a=mix(ic,C(26,46,104),np.maximum(st(.32,.12,np.linalg.norm((q-A(.29,-.72,.02))/A(1.3,1.6,.8),axis=1)),st(.05,.015,np.abs(q[:,2]+.53))*(q[:,1]<-.6))*.85); b=r*.7; return clawpaint(HANDS,(196,232,250),(96,170,226),.15)(V,mix(mix(c,a,h),mix(np.broadcast_to(C(70,116,176),V.shape),C(150,206,236),st(.0,.9,S.n0[:,2])),HR_(V)),r+(b-r)*h,m,e)
CO=grade(W1.ccoat,1.3,1.02,1.1)
def pcoat(V,c,r,m,e): g=st(.10,.22,c[:,1]-c[:,2])*st(.35,.55,c[:,1]); return c,r-.4*g,.55*g,e
fold=cloth(.05,DOWN,150,.85,3.)
FQ=quills(FR,k=.95,T=.05,o='lock',m=7,tilt=.12)
for s_ in FQ: s_['seg']=3
def furr(p0): f=W1.FR; W1.FR=[]; b=W1.blades; W1.blades=lambda p,i,k=.05: np.full(p.shape[:-1],9.); d=W1.fur(p0); W1.FR=f; W1.blades=b; return d
def cfur(V): d,t,x,i=nearest(V,FQ); k=st(.02,.0,d); return mix(np.broadcast_to(C(240,242,252),V.shape).copy(),mix(np.broadcast_to(C(176,184,214),V.shape),C(255,255,255),st(.1,.7,t)),k)
def outf(p): v=np.stack([p[:,0]*.5,p[:,1]*.5,-.6+0*p[:,0]],1); return v/np.maximum(np.linalg.norm(v,axis=1,keepdims=True),1e-6)
_s=lambda t,a,b: (t[0]+A(a[0]*np.sign(t[0][0]),*a[1:]),t[1]+A(b[0]*np.sign(t[0][0]),*b[1:]),*t[2:])
MU=[_s(t,(-.06,.10,.02),(-.02,.03,0)) if t[2]==.2 else _s(t,(0,.09,.07),(0,.02,.02)) if t[0][2]<5.3 else _s(t,(0,-.05,.02),(0,-.05,.02)) for t in MU]      # усы из-под нового носа, бакенбарды к щекам
BQ=quills(BD+MU+HB,k=.72,T=.045,o='lock',m=12,tilt=.12)+quills([(a+A(.05,-.04,-.02),b+A(.10*(1 if a[0]>0 else -1),-.05,.18),w*.62,t,n,.02,.12) for a,b,w,t,n,*_ in BD],T=.04,o='lock',m=12,tilt=-.15)
def cbeard(V): d,t,x,i=nearest(V,BQ); return mix(mix(np.broadcast_to(C(252,252,255),V.shape).copy(),C(206,220,244),st(.2,.75,t)),C(120,190,250),st(.75,1,t)*.75)
def staffp(V,c,r,m,e): q=V-ST; t=np.arctan2(q[:,1],q[:,0]); g=st(.10,.05,np.abs(np.mod(q[:,2]*1.7+t/6.283,1)-.5)); return mix(c,C(170,226,255),g*.9),r-.3*g,m,e+.35*g
PARTS=[part('Body',fbody,(-1.85,-1.25,-.02),(1.85,.9,6.0),.0105,3700,cbody,(None,skin(kw=.2)),(lambda V:st(5.0,4.8,V[:,2])*(1-HR_(V)),cloth(.02,DOWN,140,.75)),post=then(pbody,bonepaint(hq,ICEF,(214,240,252),(120,184,226),.2))),
 part('Coat',W1.coat,(-2.0,-1.3,.6),(2.0,1.3,4.85),.0115,2700,CO,(None,fold),post=pcoat),
 part('Fur',furr,(-2.0,-1.35,.5),(2.0,1.4,6.1),.0115,2500,cfur,(None,fur(r=.10,amp=.07,flow=outf,tip=.5,dark=.62)),(lambda V:st(.02,.0,nearest(V,FQ)[0]),strips(FQ,f=15,amp=.02,ro=.9,root=.75,var=.2)),strips=FQ),
 part('Beard',None,(-1.0,-1.35,2.7),(1.0,.9,5.95),.0085,0,cbeard,(None,strips(BQ,f=15,amp=.018,ro=.6,root=.75,var=.2)),strips=BQ),
 part('Hat',W1.hat,(-.7,-.8,5.4),(.7,.5,6.75),.009,400,grade(W1.chat,1.3,1.02,1.1),(None,cloth(.02,DOWN,150,.8)),post=pcoat),
 part('Gold',W1.gold,(-1.75,-1.0,.0),(1.0,.9,5.8),.0075,1300,(242,186,80),(None,metal(.26,.85,.005,.12,(110,52,40)))),
 part('Staff',W1.staff,(-1.6,-.72,.3),(-1.28,-.42,5.4),.0075,460,(64,84,150),(None,wood(const(0,0,1),.012,12,.7)),post=staffp),
 part('Ice',W1.ice,(-2.7,-1.1,4.4),(1.9,1.0,7.4),.0095,1500,(118,198,246),(None,ice(3.,.02,.08,.22)),flat=True),
 part('Gems',W1.gems,(-1.7,-.95,2.7),(.2,-.3,6.45),.0065,280,(130,232,255),(None,glowing(.8,.08))),
 eye(H_,U,(.285,-.70,.045),(.12,.10,.066),(0,-14,18),iris=(190,250,255),ring=(60,150,240),glow=1.,slit=.9,pup=.3,look=(.35,-1,0))]
CUTS={'Body':90,'Coat':90,'Fur':110,'Gold':80,'Ice':200}
def DENSE(n,p): return .7+1.3*st(4.75,4.95,p[:,2])*st(.1,-.2,p[:,1]) if n=='Body' else np.full(len(p),{'Eyes':2.2,'Coat':1.,'Fur':.6,'Beard':.62,'Ice':.55,'Gems':.6,'Staff':.7}.get(n,.8))
AOK=.22; NAME='frost'; GLOW=('Gems','Eyes')
