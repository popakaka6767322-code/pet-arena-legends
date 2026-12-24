# Эльфийка-следопыт: резная деревянная маска лесного духа, длинные волосы с косами, корсет из тиснёной кожи, плащ и юбка из листьев, лук из живого дерева
from mon import *
import elf as W1; from elf import SH,EL,WR,HA,BOW,QA,QB
HC,U=A(0,-.1,4.79),.455; hq=lambda p:(p-HC)/U
KN,AN,HP=(.32,-.08,1.36),(.34,.12,.36),(.24,.05,2.4)
HF=lambda q: su(su(ell(q,(0,.12,.27),(.70,.86,.75)),ell(q,(0,-.12,-.16),(.50,.48,.66)),.16),elfear(q),.05)   # под маской лица нет
EYEH=((.30,-.80,.05),(.20,.24,.085),(0,-10,26))
def fmask(q):   # личина: вытянутая морда лесного духа, прорези для глаз, резные скулы
    y=q[...,1]; s=ell(q,(0,-.10,-.10),(.70,.74,1.16)); s=su(s,cone(q,(0,-.50,-.10),(0,-1.04,-.44),.36,.135),.22); s=su(s,cone(q,(0,-.72,.62),(0,-1.08,-.34),.045,.085),.08); s=su(s,ell(q,(0,-.66,-.84),(.20,.17,.27)),.14)
    s=su(s,chain(q,[(.05,-.86,.12,.06),(.32,-.82,.25,.075),(.64,-.42,.50,.05)],.05),.07); s=su(s,chain(q,[(.62,-.34,.06,.05),(.46,-.62,-.26,.07),(.20,-.88,-.62,.05)],.05),.08)                                       # надбровья, скулы
    s=ss(s,ell(q,*EYEH),.04); s=ss(s,chain(q,[(0,-.98,-.64,.026),(.13,-.88,-.63,.026),(.32,-.68,-.52,.014)],.02),.025)
    for i in range(3): s=ss(s,cone(q,(.36+.07*i,-.72+.10*i,-.44+.10*i),(.20+.10*i,-.80+.10*i,-.86+.13*i),.020,.010),.02)                                                                                                    # резьба
    s=np.maximum(s,np.maximum(y+.30-.25*st(.2,-.9,q[...,2]),q[...,2]-.74)); s=np.maximum(s,-(ell(q,(0,-.10,-.10),(.70,.74,1.16))+.13))
    a=chain(q,[(.40,-.60,.56,.085),(.60,-.60,.92,.065),(.56,-.74,1.30,.05),(.72,-.66,1.72,.010)],.03); a=np.minimum(a,np.minimum(chain(q,[(.59,-.60,.90,.05),(.86,-.52,1.12,.035),(.94,-.56,1.36,.008)],.02),chain(q,[(.57,-.72,1.26,.04),(.38,-.88,1.44,.008)],.02))); return su(s,a,.05)
MK=lambda V: hq(sym(V))
def pmask(V,c,r,m,e):   # роспись: золото по прорезям, зелёные полосы, тёмные глазницы
    q=MK(V); h=np.abs(ell(q,*EYEH)); f=q[:,1]<-.3; rim=st(.05,.03,h)*f*(ell(q,*EYEH)>.004); hole=st(.01,-.02,ell(q,*EYEH))*f; c=mix(c,C(10,16,12),hole); c=mix(c,C(30,26,20),st(.04,.02,chain(q,[(0,-.98,-.64,.01),(.13,-.88,-.63,.01),(.32,-.68,-.52,.006)],.02))*.9); c=mix(c,C(34,96,66),st(.02,-.03,np.linalg.norm((q-A(0,-1.15,-.44))/A(1,1,.8),axis=1)-.15))
    g=np.minimum.reduce([cone(q,(.44,-.70,-.10),(.24,-.90,-.50),.030,.008),cone(q,(0,-.84,.62),(0,-.98,.10),.055,.010),cone(q,(.13,-.86,.56),(.07,-.98,.16),.024,.006),cone(q,(.54,-.60,-.02),(.40,-.72,-.46),.022,.006)]); w=st(.012,-.006,g)*f*(1-hole); c=mix(c,C(28,112,74),w*.95)
    c=mix(c,C(226,172,78),rim); tip=st(1.15,1.6,q[:,2]); c=mix(c,C(108,176,84),tip*.8); return c,r+(.35-r)*rim,m+.7*rim,e*(1-hole)
def bare(p): d=body(p,SH,EL,WR,HP,KN,AN,(0,.02,4.14),male=0,waist=.92,bust=.8,arm=.92,leg=.98); return d
HANDS=lambda p0: two(p0,lambda p:grip(p,(1.04,-.30,2.2),(1.01,-.17,2.45),.037,.055,.068,n=4,claw=False),lambda p:talon(p,(1.02,-.18,2.40),(.02,-.5,-1),(-1,-.3,.0),.037,n=4,curl=(22,42,34),spread=6,wr=.066,flip=-1,claw=1.9,arm=(.985,-.10,2.56)))
def fbody(p0):
    p=sym(p0); d=bare(p); d=su(d,HF(hq(p))*U,.05); a,b=HANDS(p0); d=np.minimum(su(d,a,.03),b); return su(d,foot(p,AN),.05)
def torso(p): return body(p,SH,EL,WR,HP,KN,AN,(0,.02,4.14),male=0,waist=.88,arm=.5)
def suit(p0):
    p=sym(p0); x,y,z=p[...,0],p[...,1],p[...,2]; t=bare(p); top=3.80-.10*np.exp(-(x/.07)**2)-.25*st(.0,.35,y)+.05*np.cos((x-.2)*9)*(y<0); a=np.where(x<.56,t,9)     # корсет с фигурным верхом
    d=np.maximum(a-.045,np.maximum(z-top,2.40-.14*np.exp(-(x/.16)**2)*(y<0)-z)*.8); s=.013*st(.012,.0,np.abs(np.abs(np.mod(np.arctan2(x,-y-.05)*5.2,1)-.5)-.5)/1.); d=d+s*1.6*(z>2.5)*(z<3.2); d=su(d,np.maximum(np.abs(a-.05)-.022,np.abs(z-top+.02)-.028),.012)
    d=np.minimum(d,np.maximum(np.abs(a-.07)-.035,np.abs(z-2.62+.05*x)-.062)); d=su(d,np.maximum(np.maximum(np.abs(x)-.085,np.abs(z-2.62)-.095),np.abs(y+.47)-.05),.012)                                                                      # пояс
    f=A(*WR)-A(*EL); u=((p-A(*EL))@f)/(f@f); d=np.minimum(d,np.maximum(np.where(x>.6,t,9)-.036-.012*(np.abs(np.mod(u*5,1)-.5)<.16),np.maximum(.34-u,u-.98)*.6))                                                        # наручи с ремнями
    b=np.minimum(bare(p)*(z<1.95)+9*(z>=1.95),foot(p,AN)); cuff=1.86+.10*st(.1,-.2,y); g=np.maximum(b-.042-.028*st(cuff-.18,cuff-.10,z)-.01*(np.abs(np.mod(z*3.3,1)-.5)<.12)*(z<cuff-.2),z-cuff); g=su(g,np.maximum(cone(p,(.34,.17,.22),(.34,.20,.02),.085,.06),-z),.03); d=np.minimum(d,g)
    d=np.minimum(d,np.maximum(np.abs(np.maximum(cone(p,(0,.0,4.24),(0,-.03,4.36),.165,.158),9*(z<4.18)))-.016,np.abs(z-4.29)-.035)); return np.maximum(d,-z)
def skirt_items():
    o=skirt(((9,2.52,(.40,.33),1.02,.20,.0),(9,2.56,(.42,.35),.74,.19,.5),(8,2.60,(.43,.37),.44,.16,.2)))
    for i in range(4): o.append(LV([(.36+.03*i,.02,4.17-.07*i),(.62+.05*i,.0-.02*i,4.20-.10*i),(.86+.07*i,-.02-.03*i,3.94-.2*i)],(.35,0,1),.19-.012*i,.03))
    return mirror(o)+[LV([(0,-.36,2.52),(0,-.50,2.2),(0,-.57,1.78)],(0,-1,.25),.2),LV([(0,-.38,2.58),(0,-.55,2.3),(0,-.60,2.02)],(0,-1,.25),.17)]
SK=skirt_items()
def cape_items():
    o=[]; g=np.random.RandomState(4)
    for j,z in enumerate(np.linspace(2.15,3.98,8)):
        r=.80-.34*(z-2.1)/1.9; n=4 if j%2 else 3
        for i in range(n+1):
            a=np.radians((i+(0 if j%2 else .5))*17); c=A(sin(a),cos(a),0); L=.86*g.uniform(.9,1.12); o.append(LV([(c[0]*r*.95,c[1]*(r-.12)+.10,z),(c[0]*(r+.09),c[1]*(r+.0)+.12,z-L*.5),(c[0]*(r+.12),c[1]*(r+.12)+.14,z-L)],c+A(0,0,.2),.225,.028))
    return mirror(o)
CP=cape_items()
def hair_items():
    H=lambda v: HC+A(*v)*U; K=onskull; o=long_hair(H)
    for i in range(3): o.append(strip([H(K(7,54+7*i,.05+.03*i)),H(K(30,44+6*i,.08+.03*i)),H(K(57+7*i,18,.07)),H((.70+.02*i,-.30+.1*i,-.28)),H((.66-.03*i,-.48+.06*i,-1.1)),H((.58-.06*i,-.70+.06*i,-1.75-.25*i))],(.75,-.75,.2),.095-.012*i,.045,'lock',20))
    return mirror(o)
HR=hair_items()
BR=[HC+U*A(.70,-.15,-.35),HC+U*A(.72,-.36,-1.2),HC+U*A(.62,-.68,-2.1),HC+U*A(.58,-.74,-2.7)]
def braid(p):   # косичка у виска
    P=spline(BR,16); d=np.full(p.shape[:-1],9.); 
    for i,c in enumerate(P[:-1]): r=.052*(1-.35*i/16); d=su(d,ell(p,c+A(.022*(-1)**i,0,0),(r*.95,r,r*1.35),(0,28*(-1)**i,0)),.012)
    return d
def fhair(p0):
    p=sym(p0); q=hq(p); s=cap(q,lambda x:.55*np.clip(x-.45,0,1),.03)*U; return np.minimum(s,braid(p))
def bow(p): return W1.bow(p)
def quiver(p): return W1.quiver(p)
AX=(QB-QA)/np.linalg.norm(QB-QA); AR=[(QB+A(x,y,0),l,ph) for x,y,l,ph in ((.08,.02,.60,.3),(-.07,.06,.52,1.),(.0,-.08,.66,.6),(-.02,.10,.44,.1))]; VN=[]
for c,l,ph in AR:
    s1=np.cross(AX,A(.3,.9,.2)); s1/=np.linalg.norm(s1); s2=np.cross(AX,s1)
    for k in range(3): r=s1*cos(ph+2.094*k)+s2*sin(ph+2.094*k); VN.append(strip([c+AX*(l-.30)+r*.03,c+AX*(l-.15)+r*.06,c+AX*(l+.03)+r*.05],np.cross(AX,r),.052,.014,'feather',6))
def arrows(p): return np.minimum(ribbons(p,VN,0),np.minimum.reduce([cone(p,c-AX*.1,c+AX*(l+.02),.017,.017) for c,l,_ in AR]))
def carr(V): d,t,x,i=nearest(V,VN); c=mix(np.broadcast_to(C(214,176,120),V.shape).copy(),C(196,56,44),st(.012,.0,d)); return mix(c,C(244,232,204),st(.012,0,d)*st(.55,.6,t)*st(.8,.75,t))
GM=[(0,-.505,2.62,.05),(0,-.225,4.27,.035)]
GY=(lambda Y:float(Y[np.argmax(fmask(np.stack([Y*0,Y,Y*0+.56],-1))<0)]))(np.linspace(-1.6,0,801))
def fgems(p0):
    p=sym(p0); d=np.minimum(ell(p,(0,-.53,2.62),(.05,.035,.065)),ell(p,(0,-.205,4.25),(.034,.03,.05))); return np.minimum(d,ell(p-HC,(0,GY*U,.56*U),(.032,.022,.052)))   # камень сидит на лбу маски
def crown(p0):   # венец из веточек
    p=sym(p0); q=hq(p); P=[(0,-.70,.58),(.30,-.66,.66),(.58,-.40,.62),(.74,.02,.44)]; d=chain(q,[(*c,.026) for c in spline(P,12)],.01)*U
    return np.minimum(d,ribbons(p,CR,0))
CR=[strip([HC+U*A(*a),HC+U*(A(*a)+A(*b)*.5+A(*n)*.03),HC+U*(A(*a)+A(*b))],n,.032,.014,'leaf',6) for a,b,n in [((.10,-.70,.61),(.06,-.02,.26),(0,-1,.2)),((.24,-.67,.65),(.14,.03,.22),(.3,-1,.2)),((.42,-.56,.65),(.18,.10,.18),(.6,-.8,.2)),((.58,-.40,.62),(.16,.18,.16),(.8,-.5,.2)),((.68,-.2,.55),(.12,.22,.10),(1,-.2,.2))]]
# --- краски
def cskin(V):
    p=sym(V); z=p[:,2]; c=np.broadcast_to(C(236,186,152),V.shape).copy(); k=dressed(V); c=mix(c,C(236,228,200),k); c=mix(c,C(206,150,64),st(.02,.3,k)*st(.98,.7,k)); return mix(c,C(58,74,60),st(2.62,2.56,z)*(p[:,0]<.72))
def dressed(V):   # рубашка под корсетом и штаны
    p=sym(V); u=((p-A(*SH))@(A(*EL)-A(*SH)))/((A(*EL)-A(*SH))@(A(*EL)-A(*SH))); return np.maximum(st(4.06,4.03,V[:,2]+.25*V[:,1]*(V[:,1]<0))*st(.93,.90,np.where(p[:,0]>.55,u,0)),st(2.60,2.54,V[:,2])*(p[:,0]<.72))
def pbody(V,c,r,m,e):
    q=hq(sym(V)); h=st(4.28,4.34,V[:,2]); g=(np.abs(V[:,0])>.8)*st(2.62,2.56,V[:,2])*(V[:,2]>1.6); c=mix(c,C(62,84,50),g); c=mix(c,C(196,150,72),g*st(.018,.010,np.abs(V[:,2]-2.47))); c=mix(c,C(168,128,104),h*st(-.1,-.5,q[:,1])); c,r,m,e=clawpaint(HANDS,(150,112,70),(60,40,28))(V,c,r,m,e)      # перчатки; под маской тень
    return c,r,m,e
def csuit(V):
    p=sym(V); x,y,z=p.T; c=np.broadcast_to(C(116,70,42),V.shape).copy(); c=mix(c,C(74,46,34),st(2.0,1.7,z)*.7); a=np.arctan2(x,-y-.05); return mix(c,C(46,88,58),st(.30,.33,a)*st(.92,.89,a)*(z>2.72)*(z<3.9)*(x<.55)*.92)
def psuit(V,c,r,m,e):
    p=sym(V); x,y,z=p.T; top=3.80-.10*np.exp(-(x/.07)**2)-.25*st(.0,.35,y)+.05*np.cos((x-.2)*9)*(y<0); g=np.maximum(st(.034,.026,np.abs(z-top+.02))*(x<.56),(np.maximum(np.abs(x)-.085,np.abs(z-2.62)-.095)<.0)*st(-.38,-.42,y)); g=np.maximum(g,st(.045,.037,np.abs(z-4.29))*(np.hypot(x,y)<.3)); cu=1.86+.10*st(.1,-.2,y); g=np.maximum(g,st(.022,.014,np.abs(z-cu+.02))*(z<2.1))
    lace=(y<-.25)*(z>2.76)*(z<3.62)*np.maximum(st(.016,.009,np.abs(x-.085*np.abs(np.mod(z*7,1)*2-1))),0); g=np.maximum(g,lace); f=A(*WR)-A(*EL); u=((p-A(*EL))@f)/(f@f); g=np.maximum(g,(x>.6)*np.maximum(st(.03,.02,np.abs(u-.36)),st(.03,.02,np.abs(u-.95))))
    n=.8+.4*noise(V*30,3); c=mix(c,C(226,172,78)*n[:,None],g); return c,r+(.3-r)*g,g*.75,e
def chair(V): return mix(np.broadcast_to(C(222,150,66),V.shape).copy(),C(120,66,30),st(.75,1.05,hq(V)[:,2])*.35+st(.1,.6,hq(V)[:,1])*.25)
def cbow(V):
    q=V-BOW; z=np.abs(q[:,2]); return mix(mix(np.broadcast_to(C(128,82,46),V.shape).copy(),C(94,150,70),(q[:,1]<-.14)*(z>.45)*.9),C(78,46,30),st(.27,.25,z))
def pbow(V,c,r,m,e):
    q=V-BOW; z=np.abs(q[:,2]); g=np.maximum(st(.04,.03,np.abs(z-.27)),st(1.6,1.66,z)); c=mix(c,C(236,184,84),g); v=st(.016,.006,np.abs(q[:,0]-.03*np.sin(q[:,2]*9)))*(z>.34)*(z<1.5)*(q[:,1]<.0); c=mix(c,C(120,255,170),v); return c,r+(.3-r)*g,m+g*.75,e+v*.9
fibre=const(0,0,1)
PARTS=[part('Body',fbody,(-1.3,-.75,-.03),(1.3,.65,5.4),.0085,4000,cskin,(None,skin(kw=.12)),(dressed,cloth(.012,weave=120)),post=pbody),
 part('Suit',suit,(-1.25,-.85,-.03),(1.25,.62,4.4),.0085,2200,csuit,(None,leather()),post=psuit),
 part('Skirt',None,(-1.3,-.95,1.35),(1.3,1.0,4.4),.009,1900,leafc(SK,(34,82,48),(98,150,58),(222,168,62)),(None,strips(SK,kind='leaf',f=26,amp=.010,ro=.62)),strips=SK),
 part('Cape',None,(-1.2,.0,1.1),(1.2,1.2,4.15),.0095,2300,leafc(CP,(26,66,46),(78,132,56),(206,146,54)),(None,strips(CP,kind='leaf',f=26,amp=.010,ro=.62)),strips=CP),
 part('Hair',fhair,(-.6,-.6,3.4),(.6,.65,5.45),.0065,700,chair,(None,plain(.45,g=.004,f=60)),(lambda V:st(.05,.02,nearest(V,HR)[0]),strips(HR,f=15,amp=.012,ro=.42,root=.78,var=.28)),strips=HR,seg=8),
 part('Hood',crown,(-.5,-.58,4.85),(.5,.15,5.4),.0045,420,(214,166,78),(None,metal(.3,.8,.003,.1))),
 part('Bow',bow,(.85,-.85,.2),(1.25,.35,4.2),.007,900,cbow,(None,wood(fibre,.010,14,ro=.6)),post=pbow),part('String',W1.string,(.98,0,.5),(1.1,.21,3.9),.005,90,(236,236,214),(None,plain(.6))),
 part('Quiver',quiver,(-.6,.2,2.8),(.65,.95,4.5),.009,380,(120,74,44),(None,leather()),post=lambda V,c,r,m,e:(mix(c,C(226,176,80),(np.abs(np.sin((V-QA)@((QB-QA)/np.linalg.norm(QB-QA))*9))>.93)*1.),r,m+.7*(np.abs(np.sin((V-QA)@((QB-QA)/np.linalg.norm(QB-QA))*9))>.93),e)),part('Arrows',arrows,(-.05,.25,3.95),(.85,1.1,5.1),.0055,380,carr,(None,plain(.7))),
 part('Gems',fgems,(-.15,-.6,2.0),(1.15,-.1,5.3),.006,170,(96,255,176),(None,glowing(.55,.1))),
 part('Mask',lambda p:fmask(hq(sym(p)))*U,(-.5,-.75,4.1),(.5,.1,5.65),.0045,1100,(236,224,194),(None,bone(amp=.003,ks=.6)),post=pmask),
 part('Eyes',lambda p:ell(hq(sym(p)),(.30,-.70,.05),(.14,.05,.055),(0,-10,26))*U,(-.3,-.50,4.66),(.3,-.33,4.92),.004,120,(120,255,170),(None,glowing(1.,.2)))]
AOK=.32
CUTS={'Body':150,'Suit':90,'Skirt':150,'Cape':150,'Hair':110}
def DENSE(n,p):
    q=sym(p); 
    if n=='Body': return 1+1.25*st(4.25,4.4,p[:,2])*st(.25,.05,p[:,1])
    if n=='Hair': return 1-.4*st(0,.3,p[:,1]*0+q[:,0]*0)
    return np.full(len(p),{'Eyes':2.2,'Gems':1.,'String':.25,'Suit':1.,'Cape':.62,'Skirt':.72,'Hood':1.1,'Bow':.9}.get(n,.7))
CAGE={'':.028,'Body':.035,'Gems':.012,'Arrows':.012,'Hood':.012,'String':.01,'Cape':.02,'Skirt':.02}; NAME='elf'; GLOW=('Gems','Eyes')
