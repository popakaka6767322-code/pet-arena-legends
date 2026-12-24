# Мороз-воевода: алая шуба с мехом и золотым шитьём, борода до пояса, шапка с ледяным венцом, посох-снежинка в правой руке (x<0)
from sdf import *
from props import flat_
SCALE=1.1
SH,EL,WR,HA=(.88,.06,4.32),(1.3,.2,3.5),(1.42,-.26,2.88),(1.44,-.44,2.7)
LG=[(.34,.08,2.5),(.42,-.1,1.5),(.44,.12,.5),(.46,-.02,.2)]; HC=A(0,-.3,5.28)
def torso(p): d=ell(p,(0,.05,2.8),(.6,.5,.45)); d=su(d,ell(p,(0,.04,4.0),(.86,.6,.72)),.3); return su(d,cone(p,(0,.05,4.5),(0,-.18,5.0),.42,.34),.2)
def head(p):
    q=(p-HC)/.86; d=ell(q,(0,.04,.08),(.5,.53,.52)); d=su(d,ell(q,(0,-.2,-.22),(.4,.38,.32)),.14); d=su(d,cone(q,(.06,-.5,.2),(.42,-.3,.24),.13,.12),.07); d=su(d,cone(q,(0,-.54,.12),(0,-.68,-.08),.075,.125),.05); d=su(d,ell(q,(.1,-.58,-.1),(.07,.08,.065)),.035)
    d=su(d,ell(q,(.3,-.4,-.1),(.17,.15,.13)),.06); return ss(d,ell(q,(.22,-.52,.07),(.15,.13,.075),(0,-14,18)),.03)*.86
def hand(p):
    d=ell(p,HA,(.17,.2,.21))
    for z in (-.14,-.045,.05,.145): d=su(d,chain(p,[(1.54,-.4,2.7+z,.075),(1.57,-.64,2.7+z,.068),(1.38,-.66,2.7+z,.06)],.02),.025)
    return d
def body(p0):
    p=sym(p0); d=su(torso(p),head(p),.08); d=su(d,chain(p,[(*SH,.3),(*EL,.22),(*WR,.17),(*HA,.15)],.1),.1); d=su(d,hand(p),.05); d=su(d,chain(p,[(*LG[0],.34),(*LG[1],.25),(.43,.02,1.1,.27),(*LG[2],.2)],.12),.14)
    d=su(d,ell(p,(.48,-.2,.2),(.24,.48,.21)),.08); d=su(d,ell(p,(.5,-.56,.24),(.17,.2,.17)),.06); return np.maximum(d,-p0[...,2])
# шуба: овал, радиус которого меняется с высотой; складки растут к подолу
def coatd(p0):
    x,y,z=p0[...,0],p0[...,1],p0[...,2]; t=np.arctan2(x,-(y-.05)); rx_=np.interp(z,[.5,1.6,2.75,3.1,4.0,4.55,5.0],[1.12,.98,.72,.72,.92,.8,.4]); k=np.interp(z,[.5,1.6,2.75,3.1,4.0,4.55,5.0],[1.02,.88,.63,.6,.68,.58,.36])
    f=st(2.7,.9,z); r=1+f*(.055*np.sin(t*9+.6*np.sin(t*2))+.025*np.sin(t*17+1)); return (np.hypot(x/rx_,(y-.05)/k)-r)*np.minimum(rx_,k)*.82
def slit(p0): return np.abs(p0[...,0])-(.05+.42*st(2.7,.6,p0[...,2]))     # разрез спереди
def coat(p0):
    p=sym(p0); y,z=p0[...,1],p0[...,2]; d=coatd(p0); s=np.maximum(np.maximum(d,np.maximum(.72-z,z-4.7)),-np.maximum(d+.1,z-2.62)); s=np.maximum(s,-np.maximum(np.maximum(slit(p0),y-.1),z-2.72))
    a=chain(p,[(.74,.05,4.3,.42),(1.08,.13,3.95,.36),(*EL,.34),(1.39,-.06,3.14,.41)],.1); u=A(*WR)-A(*EL); u/=np.linalg.norm(u); a=np.maximum(a,(p-A(1.39,-.1,3.12))@u); return su(s,a,.1)
def fluff(d,p,a=.075): return d-a*(noise(p*5.5,4)-.35)-a*.6*(noise(p*11,6)-.5)
def rim(a,b,r): return np.hypot(a,b)-r
g_=np.random.RandomState(8); FR=[]
def furring(c,rx_,ry_,z,L,n,w,fl,a0=0,a1=360,lift=0):
    for a in np.linspace(a0,a1,n,endpoint=a1-a0<360): o=A(sin(radians(a)),-cos(radians(a)),0); FR.append((A(c[0]+o[0]*rx_,c[1]+o[1]*ry_,z+lift*abs(o[0])),A(c[0]+o[0]*(rx_+fl),c[1]+o[1]*(ry_+fl),z+lift*abs(o[0])-L*g_.uniform(.8,1.2)),w,.17,o+A(0,0,.4),.02,.1))
furring((0,.05),.42,.36,4.98,.42,13,.3,.5,28,332); furring((0,.08),.82,.52,4.82,.55,17,.32,.42,34,326); furring((0,.08),1.05,.58,4.62,.62,17,.32,.32,42,318)
def fur(p0):
    p=sym(p0); y,z=p0[...,1],p0[...,2]; d=coatd(p0); s=slit(p0); b=np.hypot(p[...,0]/.5,(y+.24)/.5); u=A(*WR)-A(*EL); u/=np.linalg.norm(u); q=p-A(1.4,-.12,3.08); h=q@u; r=np.linalg.norm(q-h[...,None]*u,axis=-1)
    hem=np.maximum(rim(np.maximum(np.abs(d+.03)-.03,0),np.maximum(np.abs(z-.76)-.07,0),.12),np.where(y<.1,-s-.05,-9)); ed=np.where((y<0)&(z<2.75)&(z>.6),rim(np.maximum(np.abs(d+.03)-.02,0),s,.095),9.); mid=np.where((y<0)&(z>2.6)&(z<4.6),rim(d,p[...,0]*.8,.1),9.)
    e=np.minimum(np.minimum(hem,ed),mid); cuff=rim(np.maximum(np.abs(r-.36)-.03,0),np.maximum(np.abs(h)-.08,0),.12); brim=rim(np.maximum(np.abs(b-1)*.5-.02,0),np.maximum(np.abs(z-5.72+.12*(y+.24))-.1,0),.13)
    return np.minimum(blades(p0,FR,.05),fluff(np.minimum(np.minimum(e,cuff),brim),p0))
def hat(p): return su(ell(p,(0,-.16,5.95),(.5,.5,.55)),ell(p,(0,-.02,6.32),(.3,.32,.28)),.2)
def gold(p0):   # пояс с пряжкой, цепь плаща, ободки рукавов и посоха
    p=sym(p0); z=p0[...,2]; d=coatd(p0); b=np.maximum(np.abs(d)-.07,np.abs(z-2.9)-.15); b=np.minimum(b,np.maximum(np.abs(d)-.1,np.abs(np.abs(z-2.9)-.14)-.03)); q=p0-A(0,-.66,2.9); k=np.maximum(np.maximum(np.maximum(np.abs(q[...,0]),np.abs(q[...,2]))-.24,(np.abs(q[...,0])+np.abs(q[...,2]))*.71-.26),np.abs(q[...,1])-.1); b=np.minimum(b,k)
    b=np.minimum(b,np.minimum(ell(p,(.42,-.62,4.34),(.12,.09,.12)),chain(p,[(.42,-.66,4.3,.035),(.2,-.74,4.12,.035),(0,-.77,4.06,.035)],.01)))
    s=p0-ST; r=np.hypot(s[...,0],s[...,1]); c=np.minimum(np.maximum(r-.12,np.abs(np.abs(s[...,2]-.05)-.36)-.05),su(ell(s,(0,0,2.62),(.15,.15,.13)),cone(s,(0,0,2.6),(0,0,2.95),.13,.2),.05)); c=np.minimum(c,cone(s,(0,0,-2.3),(0,0,-2.6),.09,.015)); return np.minimum(b,c)
BD=[]
for j,(z,L,n,sp,w) in enumerate(((5.0,2.1,5,.2,.34),(4.98,1.6,6,.36,.3),(5.02,1.15,7,.44,.26))):
    for i in range(n): x=(i/(n-1)*2-1)*sp; BD.append((A(x,-.62-.05*j+.35*abs(x),z),A(x*1.35+.04*(i%2-.5),-.98-.04*j+.25*abs(x),z-L*(1-.45*(abs(x)/sp)**2)*g_.uniform(.94,1.06)),w,.17,A(x*.8,-1,.25),.015,.1))
MU=[]
for s in (1,-1):
    MU+=[(A(.03*s,-.84,5.1),A(.62*s,-.86,4.74),.19,.15,A(.2*s,-1,.5),.012,.12),(A(.05*s,-.86,5.07),A(.4*s,-.98,4.55),.17,.14,A(.2*s,-1,.4),.012,.08),(A(.38*s,-.52,5.2),A(.66*s,-.5,4.6),.2,.14,A(s,-.7,0),.015,.08)]
    MU+=[(A(.07*s,-.77,5.44),A(.44*s,-.66,5.66),.12,.13,A(.1*s,-1,.5),.02,.04),(A(.2*s,-.75,5.48),A(.56*s,-.52,5.6),.1,.12,A(.3*s,-1,.5),.015,.04)]
HB=[(A(.3*x,.02+.3*(1-x*x),5.62),A(.46*x,.3+.34*(1-x*x),4.62-.1*(1-abs(x))),.26,.16,A(x,1.2-abs(x),.2),.02,.08) for x in np.linspace(-1,1,8)]
def beard(p): return np.minimum(su(blades(p,BD,.045),blades(p,MU,.03),.03),blades(p,HB,.05))
ST=A(-1.44,-.58,2.7)
def staff(p):
    q=p-ST; z=q[...,2]; t=np.arctan2(q[...,1],q[...,0]); r=np.hypot(q[...,0],q[...,1]); return np.maximum(r-.075-.012*np.sin(t*2+z*7),np.abs(z-.15)-2.5)
SC=A(0,0,3.45); SF=[]
for i in range(6):
    a=radians(60*i+30); o=A(cos(a),0,sin(a)); SF.append((SC+o*.1,SC+o*1.02,.115,.45))
    for s in (1,-1): m=A(cos(a+s*.95),0,sin(a+s*.95)); SF.append((SC+o*.48,SC+o*.48+m*.36,.06,.5))
CR=[(A(sin(a)*.42,-.24-cos(a)*.42,5.78),A(sin(a)*.62,-.24-cos(a)*.6,5.86+L),.12,.6) for a,L in zip(np.radians([0,40,-40,82,-82,125,-125,180]),(1.05,.8,.8,.62,.62,.5,.5,.5))]
SP=[(A(s*x,y,4.55),A(s*(x+dx),y+dy,4.55+L),w,.6) for s in (1,-1) for x,y,dx,dy,L,w in ((.86,.12,.5,.05,1.1,.17),(1.06,-.12,.62,-.12,.72,.14),(.95,.36,.4,.4,.8,.14),(.62,.4,.12,.45,.85,.13))]
def ice(p):
    d=np.full(p.shape[:-1],9.); q=p-ST
    for c in SF: d=np.minimum(d,crystal(q,*c))
    for c in CR+SP: d=np.minimum(d,crystal(p,*c))
    return d
def gems(p0): return np.minimum(np.minimum(ell(p0-ST,SC,(.2,.2,.2)),ell(p0,(0,-.78,2.9),(.12,.08,.12))),ell(p0,(0,-.79,4.04),(.1,.07,.13)))
def eyes(p0): return ell((sym(p0)-HC)/.86,(.215,-.455,.07),(.105,.08,.06),(0,-14,18))*.86
def cbody(p0):
    c,N,ao,cv=paintbase(body,p0,C(226,190,186),C(250,222,214),C(176,140,170),C(255,240,234),C(120,84,120),(7,7,6),.14,1.2); p=sym(p0); q=(p-HC)/.86; z=p[...,2]
    c=mix(c,C(226,96,96),inside(ell(q,(0,-.66,-.06),(.17,.14,.14)),.08)*.75); c=mix(c,C(228,110,112),np.exp(-(np.linalg.norm(q-A(.32,-.44,-.08),axis=-1)/.13)**2)*.7); c=mix(c,C(84,70,130),inside(ell(q,(.22,-.5,.07),(.17,.15,.1),(0,-14,18)),.03)*.8)
    g=paintbase(body,p0,C(52,74,150),C(104,140,214),C(30,40,96),C(170,206,250),C(20,24,66),(7,7,7),.3,1.4)[0]; b=paintbase(body,p0,C(150,34,46),C(206,66,64),C(86,18,44),C(250,150,120),C(50,10,34),(7,7,7),.3,1.4)[0]; b=mix(b,C(246,200,96),st(.05,.03,np.abs(z-1.28+.18*np.cos(np.arctan2(p[...,0]-.43,-p[...,1])*3)))*.9)
    c=np.where((p[...,0]>1.0)[...,None],g,c); c=np.where(((z<3.9)&(p[...,0]<1.0))[...,None],g,c); return np.where((z<1.45)[...,None],b,c)
def flake(u,v,r):   # вышитая снежинка
    a=np.arctan2(v,u); R_=np.hypot(u,v); k=np.pi/3; a=np.abs((a%k)-k/2); x,y=R_*np.cos(k/2-a)*0+R_*np.cos(a),R_*np.sin(a); return np.minimum(stroke(x,y,[(0,0,r,0)]),stroke(x,y,[(r*.55,0,r*.82,r*.22),(r*.3,0,r*.48,r*.15)]))
def ccoat(p0):
    c,N,ao,cv=paintbase(coat,p0,C(178,28,44),C(226,64,62),C(104,14,46),C(255,140,110),C(58,6,38),(6,6,3),.22,1.5); x,y,z=p0[...,0],p0[...,1],p0[...,2]; t=np.arctan2(x,-(y-.05)); o=(np.abs(x)<1.25)&(coatd(p0)>-.07); G=C(255,206,104)
    sleeve=sym(p0)[...,0]>np.interp(z,[2.6,3.4,4.4],[1.0,.96,.84]); on=(o&~sleeve).astype(float)
    n=8; tt=((t/(2*np.pi)*n)%1-.5)*2*np.pi/n*.98; f=flake(tt,z-1.95,.3); c=mix(c,G,st(.035,.018,f)*on*.95); w=np.abs(z-1.32-.09*np.cos(t*16)); c=mix(c,G,st(.04,.02,w)*on*.95); c=mix(c,G,st(.03,.015,np.abs(z-1.12))*on*.9)
    p=sym(p0); u=A(*WR)-A(*EL); u/=np.linalg.norm(u); h=(p-A(*EL))@u; c=mix(c,G,(st(.035,.015,np.abs(h-.2))+st(.035,.015,np.abs(h-.02-.05*np.cos(np.arctan2(p[...,1]-.05,p[...,0]-1.32)*8))))*sleeve*.95)
    fr=st(1.7,.8,z+.5*(noise(p0*2.6,3)-.5)); c=mix(c,C(206,232,255),fr*.62*on); return mix(c,C(60,10,40),(~o&~sleeve&(z<2.6)).astype(float)*.55)
def cfur(p): t=np.where(fur(p)<9,along(p,FR),0); n=noise(p*A(9,9,5),5); c=mix(np.broadcast_to(C(196,204,232),p.shape).copy(),C(252,252,255),st(.25,.75,n*.7+.35*np.clip(t,0,1))); return c*(.86+.2*noise(p*16,7))[...,None]
def cbeard(p): t=along(p,BD+MU+HB); c=mix(np.broadcast_to(C(252,252,255),p.shape).copy(),C(200,216,240),st(.2,.75,t)); c=mix(c,C(120,190,246),st(.7,1,t)*.85); return c*(.72+.42*noise(p*A(15,15,2.4),5))[...,None]
def chat(p0): c=paintbase(hat,p0,C(178,28,44),C(230,70,66),C(104,14,46),C(255,150,110),C(58,6,38),(6,6,6),.2)[0]; a=np.arctan2(p0[...,0],-(p0[...,1]+.12)); return mix(c,C(255,206,104),st(.05,.03,np.abs(((a/(2*np.pi)*6)%1)-.5)*.6))
def cgold(p): return paintbase(gold,p,C(228,168,66),C(255,224,124),C(150,86,50),C(255,246,186),C(96,48,36),(8,8,8),.14,1.4)[0]
def cice(p0): N=normal(ice,p0.reshape(-1,3)).reshape(p0.shape); return mix(mix(np.broadcast_to(C(120,196,246),p0.shape).copy(),C(226,250,255),st(-.2,.9,N[...,2]+.4*N[...,0]-.3*N[...,1])),C(74,124,220),st(0,-.8,N[...,2])*.7)
PARTS=[('Body',body,(-1.8,-1.2,-.02),(1.8,.9,6.0),.032,4200,False,1024,cbody,.6,0),('Coat',coat,(-2.0,-1.3,.6),(2.0,1.3,4.85),.034,5200,False,1024,ccoat,.75,0),('Fur',fur,(-2.0,-1.35,.5),(2.0,1.4,6.1),.032,4600,False,256,cfur,.95,0),('Beard',beard,(-1.0,-1.35,2.7),(1.0,.9,5.95),.022,2400,False,256,cbeard,.7,0),
 ('Hat',hat,(-.7,-.8,5.4),(.7,.5,6.75),.03,500,False,128,chat,.75,0),('Gold',gold,(-1.75,-1.0,.0),(1.0,.9,5.8),.021,1700,False,128,cgold,.25,0),('Staff',staff,(-1.6,-.72,.3),(-1.28,-.42,5.4),.018,500,False,128,lambda p: mix(np.broadcast_to(C(60,72,130),p.shape).copy(),C(150,190,240),noise(p*A(9,9,3),5))*1.,.5,0),
 ('Ice',ice,(-2.7,-1.1,4.4),(1.9,1.0,7.4),.024,1500,True,128,cice,.15,.35),('Gems',gems,(-1.7,-.95,2.7),(.2,-.3,6.45),.016,320,False,64,flat_((150,236,255)),.2,1.),('Eyes',eyes,(-.35,-1.0,5.2),(.35,-.6,5.5),.01,160,False,64,flat_((170,244,255)),.3,1.)]
