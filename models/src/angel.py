# Крылатый страж: латы белого золота, глухой шлем с сияющей щелью, четыре ряда белых перьев, меч света в правой руке (x<0)
from sdf import *
from props import flat_
from goblin import poly
SH,EL,WR,HA=(.86,.05,4.3),(1.2,.24,3.4),(1.34,-.22,2.6),(1.36,-.4,2.36)
LG=[(.32,.05,2.7),(.42,-.16,1.65),(.44,.08,.62),(.45,.0,.3)]; HC=A(0,-.1,5.3)
def torso(p):
    d=ell(p,(0,.05,2.75),(.46,.38,.34)); d=su(d,cone(p,(0,.04,3.0),(0,.02,3.5),.36,.38),.15); d=su(d,ell(p,(0,.0,4.0),(.72,.48,.56)),.2); d=su(d,ell(p,(.32,-.26,4.08),(.34,.26,.3)),.08); return su(d,cone(p,(0,.0,4.4),(0,-.06,5.0),.26,.2),.12)
def helm(p):
    q=p-HC; d=ell(q,(0,.02,.1),(.42,.47,.47)); d=su(d,cone(q,(0,-.05,-.1),(0,-.14,-.36),.38,.28),.1); d=su(d,blade(q,(0,-.42,-.42),(0,-.4,.56),.16,.12,(1,0,0),.03),.06); x,y,z=q[...,0],q[...,1],q[...,2]
    d=ss(d,np.maximum(np.abs(z-.06-.18*x)-.05,np.maximum(y+.2,x-.34)),.02); d=ss(d,np.maximum(x-.035,np.maximum(np.abs(z+.2)-.2,y+.3)),.02); d=su(d,blade(q,(0,-.3,.5),(0,.62,.62),.18,.08,(1,0,0),.03,0),.05)
    return su(d,ss(blade(q,(.38,-.05,.12),(.72,.5,.75),.22,.07,(1,0,.2),.02,.05),ell(q,(.5,-.1,.0),(.03,.03,.03)),.01),.04)
def body(p0):   # латы целиком: туловище, руки, ноги
    p=sym(p0); d=su(torso(p),helm(p),.03); d=su(d,chain(p,[(*SH,.3),(1.05,.16,3.85,.27),(*EL,.19),(1.28,.0,3.0,.24),(*WR,.16)],.08),.1); d=su(d,ell(p,HA,(.17,.19,.2)),.05)
    for z in (-.12,-.04,.04,.12): d=su(d,chain(p,[(1.44,-.4,2.36+z,.065),(1.47,-.6,2.36+z,.06),(1.28,-.6,2.36+z,.05)],.02),.025)
    d=su(d,chain(p,[(*LG[0],.36),(.38,-.08,2.2,.32),(*LG[1],.23),(.44,.02,1.2,.24),(*LG[2],.16)],.1),.14); d=su(d,ell(p,(.42,-.36,1.68),(.17,.12,.22)),.04); d=su(d,chain(p,[(*LG[2],.17),(.45,-.0,.28,.18),(.46,-.42,.14,.13),(.46,-.68,.12,.05)],.06),.06); d=su(d,ell(p,(1.24,.36,3.42),(.13,.14,.17)),.04); return d
PL=[]
def ring(n,z,r,L,w,fl,ph=0,skip=lambda a:False):
    for i in range(n):
        a=2*np.pi*(i+ph)/n; o=A(sin(a),-cos(a),0)
        if not skip(a): PL.append((A(o[0]*r[0],o[1]*r[1]+.03,z),A(o[0]*(r[0]+fl),o[1]*(r[1]+fl)+.03,z-L),w,.09,o,.05,.05))
ring(8,2.98,(.42,.36),.85,.36,.22)
def armor(p0):   # золото: наплечники, ворот, пояс, кромки
    p=sym(p0); x,y,z=p[...,0],p[...,1],p[...,2]; d=np.full(x.shape,9.)
    for i,(cx,cz,r) in enumerate(((.98,4.62,.48),(1.08,4.38,.46),(1.16,4.12,.42))): c=(cx,.05,cz); s=ell(p,c,(r,r,.34),(0,28+10*i,0)); d=np.minimum(d,np.maximum(np.maximum(s,-s-.07),cz-.05-z+.5*(x-cx)))
    d=su(d,blade(p,(1.1,.05,4.8),(1.75,.25,5.35),.26,.1,(.3,-1,0),.02,.05),.04); t=torso(p); d=np.minimum(d,np.maximum(np.maximum(t-.07,-t-.03),np.abs(z-3.0)-.13)); d=np.minimum(d,np.maximum(np.maximum(t-.09,-t-.03),np.maximum(np.abs(z-4.62-.25*x)-.09,-.0*z)))
    d=np.minimum(d,blades(p,PL,.02)); w=np.maximum(np.abs(np.abs(x-0)-.0)-.05,9*0+np.maximum(t-.08,-t-.03)); d=np.minimum(d,np.maximum(np.maximum(w,np.abs(z-3.85)-.72),y)); return np.minimum(d,np.maximum(np.abs(chain(p,[(*EL,.25),(1.28,.0,3.0,.3),(*WR,.24)],.08))-.035,np.maximum(np.abs(z-2.86)-.3,1.0-x)))
def tabard(p): 
    L=[(A(x,-.42,2.85),A(x*1.5,-.75,1.0+.25*abs(x)*3),.3,.07,A(0,-1,.1),.12,.07) for x in (-.17,.17)]+[(A(x,.45,2.85),A(x*1.6,.95,.95),.3,.07,A(0,1,.1),.12,.07) for x in (-.2,.2)]; return blades(p,L,.05)
ARM=[A(.32,.5,4.3),A(1.3,.95,5.5),A(2.6,.75,5.9)]; E1,E2=A(.62,.05,.78),A(.02,.35,-.94); WN=np.cross(E1,E2); WN/=np.linalg.norm(WN); FE=[]
for lay,(n,L1,L2,w,off) in enumerate([(15,3.3,2.5,.3,0),(12,2.1,1.7,.27,.09),(10,1.2,1.0,.25,.16),(8,.7,.6,.22,.22)]):
    for i in range(n):
        t=i/(n-1); al=radians(2+92*t**.7); u=E1*cos(al)+E2*sin(al); u/=np.linalg.norm(u); s=(1-t)*2; j=min(int(s),1); o=ARM[j]+(ARM[j+1]-ARM[j])*(s-j) if t<1 else ARM[0]; L=L1+(L2-L1)*t+.14*(i%2); FE.append((o+WN*off,o+WN*off+u*L,w,.07,WN,.05,-.2))
def wing(p):
    d=chain(p,[(*ARM[0],.18),(*ARM[1],.17),(*ARM[2],.1)],.08)
    for it in FE: d=add(d,p,lambda q:blade(q,*it),np.minimum(it[0],it[1])-it[2],np.maximum(it[0],it[1])+it[2],.02)
    return d
def wingr(p): return wing(p*A(-1,1,1))
SW=A(-1.37,-.42,2.36); BL=[(-.17,.42),(-.2,1.2),(-.14,3.0),(0,3.75),(.14,3.0),(.2,1.2),(.17,.42)]
def sv(p): q=p-SW; return q[...,1],q[...,2],q[...,0]
def hilt(p): y,z,x=sv(p); q=np.stack([x,np.abs(y),z],-1); d=cone(q,(0,0,-.5),(0,0,.35),.07,.075); d=np.minimum(d,ell(q,(0,0,-.58),(.12,.12,.13))); return np.minimum(d,chain(q,[(0,0,.36,.12),(0,.42,.42,.09),(0,.72,.66,.02)],.04))
def bladef(p): y,z,x=sv(p); b=poly(y,z,BL); return np.maximum(b,np.abs(x)-.065*np.clip(-b/.12,.1,1))
def halo(p0):
    q=p0-A(0,.42,5.75); n=A(0,-1,.25); n/=np.linalg.norm(n); h=q@n; e=q-h[...,None]*n; r=np.linalg.norm(e,axis=-1); a=np.arctan2(e[...,0],e[...,2]); w=.05+.3*np.maximum(0,np.cos(a*6))**14*1; return np.maximum(np.maximum(np.abs(r-.78-w*.5+.05)-w*.5,np.abs(h)-.035),-9)*.7
def glow(p0): p=sym(p0); q=p-HC; x,y,z=q[...,0],q[...,1],q[...,2]; d=np.maximum(ell(q,(0,.0,.08),(.38,.4,.42)),np.maximum(np.abs(z-.06-.18*x)-.06,np.maximum(y+.12,x-.33))); return np.minimum(d,crystal(p,(0,-.42,4.45),(0,-.55,3.95),.12,.6))
def cbody(p0):
    c,N,ao,cv=paintbase(body,p0,C(202,204,220),C(246,246,252),C(116,120,160),C(255,255,255),C(60,60,100),(3,3,3),.14,1.8); p=sym(p0); g=((np.abs(p[...,2]-.62)<.07)|(p[...,1]<-.52)&(p[...,2]<.4)|(np.abs(p[...,2]-1.32)<.05)|(np.abs(p[...,2]-2.05)<.05)&(p[...,0]<.8))*(p[...,0]<.9); c=mix(c,C(232,184,92)*1.,g*.9); return mix(c,C(70,74,118),((p[...,2]>4.72)&(p[...,2]<4.9))*.6)
def carm(p0): return paintbase(armor,p0,C(222,170,78),C(255,230,142),C(150,96,58),C(255,250,206),C(92,56,44),(4,4,4),.2,1.6)[0]
def cwing(p0): p=sym(p0); t=along(p,FE); c=mix(mix(np.broadcast_to(C(250,244,232),p.shape).copy(),C(240,226,204),st(.1,.5,t)),C(244,190,110),st(.72,1.,t)); return c*(.9+.14*noise(p*A(12,12,12),4))[...,None]
def ctab(p): c=mix(np.broadcast_to(C(52,92,168),p.shape).copy(),C(30,50,110),st(2.8,1.2,p[...,2])); s=np.abs(np.hypot(p[...,0],p[...,2]-2.0)-.18); c=mix(c,C(250,212,120),st(.05,.03,s)); return c*(.8+.3*noise(p*A(12,12,3),5))[...,None]
PARTS=[('Body',body,(-1.65,-.95,-.02),(1.65,.75,6.2),.03,6600,False,1024,cbody,.3,0),('Armor',armor,(-1.95,-.85,1.9),(1.95,.85,5.6),.026,3000,False,256,carm,.25,0),('Tabard',tabard,(-.65,-.95,.8),(.65,1.15,3.1),.028,500,False,128,ctab,.9,0),('WingL',wing,(.1,.0,1.2),(5.2,2.4,9.2),.036,3000,False,512,cwing,.7,.12),('WingR',wingr,(-5.2,.0,1.2),(-.1,2.4,9.2),.036,3000,False,512,cwing,.7,.12),
 ('Hilt',hilt,(-1.6,-1.25,1.6),(-1.15,.45,3.2),.018,460,False,64,flat_((236,190,96)),.3,0),('Blade',bladef,(-1.5,-.7,2.7),(-1.25,-.15,6.2),.018,260,False,64,flat_((255,244,190)),.2,1.),('Halo',halo,(-1.25,.0,4.5),(1.25,.9,7.0),.022,900,False,64,flat_((255,226,130)),.3,1.),('Eyes',glow,(-.4,-.7,3.9),(.4,-.1,5.6),.014,260,False,64,flat_((150,230,255)),.3,1.)]
