# Скелет-страж: древний солдат, в груди и глазах горит огонь. Меч в правой руке (x<0), щит в левой
from sdf import *
from props import flat_
from goblin import poly
SH,EL,WR,HA=(.72,.06,3.9),(.98,.2,3.08),(1.08,-.2,2.52),(1.1,-.36,2.36)
LG=[(.3,.05,2.42),(.38,-.12,1.4),(.4,.14,.36)]
def bone(p,a,b,r,k=1.5): return su(cone(p,a,b,r,r),np.minimum(ell(p,a,(r*k,)*3),ell(p,b,(r*k,)*3)),.09)
RB=[(3.02,.42,.34),(3.24,.5,.4),(3.46,.55,.43),(3.68,.54,.41),(3.9,.42,.33)]
def ribs(p):
    x,y,z=p[...,0],p[...,1],p[...,2]; d=np.full(p.shape[:-1],9.); dr=[]
    for i,(h,a,b) in enumerate(RB):
        r=np.hypot(x/a,y/b); q=np.hypot(np.abs(r-1)*np.minimum(a,b),z-h-.38*y+.05)-.062
        if i<2: q=np.maximum(q,-(np.hypot(x,y+b)-(.36-.13*i)))   # нижние рёбра не сходятся
        d=su(d,q,.03)
    return su(d,cone(p,(0,-.4,3.2),(0,-.33,3.78),.075,.11),.06)
def spine(p):
    d=cone(p,(0,.2,2.45),(0,.12,4.3),.07,.07)
    for i in range(12): z=2.5+.16*i; y=.2+.14*sin((z-2.4)*1.7); d=su(d,ell(p,(0,y,z),(.13,.12,.062)),.03); d=su(d,cone(p,(0,y+.05,z),(0,y+.24,z-.06),.04,.02),.03)
    return d
def skull(p):
    d=ell(p,(0,-.08,4.88),(.47,.52,.46)); d=su(d,ell(p,(0,-.36,4.56),(.29,.26,.24)),.1); d=su(d,ell(p,(.3,-.36,4.62),(.13,.16,.09),(0,20,-25)),.06); d=su(d,cone(p,(.06,-.55,4.98),(.38,-.42,5.02),.06,.07),.06)
    d=ss(d,ell(p,(.195,-.58,4.8),(.145,.2,.13),(0,-14,8)),.04); d=ss(d,ell(p,(.045,-.62,4.58),(.05,.14,.085),(0,14,0)),.025); d=ss(d,ell(p,(.42,-.16,4.5),(.12,.2,.14)),.06)
    x=p[...,0]; t=np.maximum(np.abs(((x/.105)%1)-.5)*.105-.012,-9); return np.maximum(d,-np.maximum(np.maximum(t,p[...,2]-4.45),p[...,1]+.42)*1.)
def jawb(p0):
    p=sym(p0); d=chain(p,[(.33,-.08,4.6,.05),(.31,-.16,4.3,.075),(.17,-.5,4.18,.08),(0,-.58,4.17,.085)],.05); x=p[...,0]
    for i in range(3): d=su(d,ell(p,(.052+.105*i,-.57+.05*i*i,4.3),(.043,.045,.075)),.015)
    return d
def hand(p):
    d=ell(p,HA,(.09,.11,.12))
    for z in (-.1,-.03,.04,.11): d=su(d,chain(p,[(1.15,-.36,2.36+z,.04),(1.17,-.52,2.36+z,.036),(1.05,-.53,2.36+z,.032)],.015),.02)
    return d
def body(p0):
    p=sym(p0); d=su(spine(p),ribs(p),.04); d=su(d,cone(p,(0,.08,4.2),(0,-.02,4.55),.09,.12),.05); d=su(d,skull(p),.05)
    d=su(d,chain(p,[(.05,-.3,3.92,.055),(.4,-.14,4.05,.05),(.72,.02,4.0,.07)],.04),.04); d=su(d,ell(p,(.4,.33,3.75),(.22,.06,.28),(12,0,-18)),.05)
    pl=su(ell(p,(.24,.1,2.52),(.26,.17,.24),(0,28,0)),ell(p,(0,.2,2.48),(.16,.12,.2)),.08); pl=ss(pl,ell(p,(.2,-.12,2.6),(.14,.16,.12)),.05); d=su(d,pl,.05)
    d=su(d,bone(p,SH,EL,.075,1.7),.05); a,b=A(*EL),A(*WR); o=A(.055,.02,0); d=su(d,np.minimum(bone(p,a+o,b+o*.7,.045,1.6),bone(p,a-o,b-o*.7,.042,1.6)),.04); d=su(d,hand(p),.04)
    d=su(d,bone(p,LG[0],LG[1],.1,1.6),.05); d=su(d,ell(p,(.38,-.24,1.4),(.1,.07,.12)),.04); d=su(d,bone(p,LG[1],LG[2],.075,1.7),.05); d=su(d,cone(p,(.48,.02,1.3),(.5,.14,.4),.035,.035),.03)
    f=ell(p,(.4,.22,.2),(.11,.16,.13))
    for i,x in enumerate((.3,.39,.48,.56)): f=su(f,chain(p,[(.38+.02*i,.1,.28,.05),(x,-.24,.13,.045),(x+.01,-.46+.05*abs(i-1),.06,.045)],.03),.02)
    return su(d,f,.05)
def hel(p):   # шлем: чаша, щёки, гребень
    s=ell(p,(0,-.06,4.94),(.56,.62,.55)); d=np.maximum(np.maximum(s,-s-.07),4.98-p[...,2]+.0*p[...,1]); d=np.minimum(d,np.maximum(np.maximum(ell(p,(0,-.06,4.9),(.58,.64,.6)),-ell(p,(0,-.06,4.9),(.5,.56,.54))),np.maximum(np.abs(p[...,2]-5.0)-.06,-9)))
    c=np.maximum(np.maximum(ell(p,(0,-.06,4.8),(.56,.62,.75)),-ell(p,(0,-.06,4.8),(.5,.56,.72))),np.maximum(np.hypot((p[...,1]+.22)*1.25,(p[...,2]-4.72)*.7)-.3,.3-p[...,0])); d=su(d,c,.03)
    n=np.maximum(np.maximum(s-.02,-s-.06),np.maximum(np.maximum(p[...,0]-.055,p[...,1]+.3),np.maximum(4.62-p[...,2],p[...,2]-5.1))); d=su(d,n,.03)
    q=np.hypot(p[...,1]+.02,p[...,2]-4.95); return np.minimum(d,np.maximum(np.maximum(np.abs(p[...,0])-.05,np.abs(q-.6)-.07),4.95-p[...,2]-.3*(p[...,1]+.1)))
def shp(p):   # наплечники из трёх пластин
    d=np.full(p.shape[:-1],9.)
    for i,(z,r) in enumerate(((3.98,.36),(3.84,.37),(3.7,.36))): c=(.76+.05*i,.05,z); s=ell(p,c,(r,r*.95,.27),(0,24+10*i,0)); d=np.minimum(d,np.maximum(np.maximum(s,-s-.05),c[2]-.02-p[...,2]+.35*(p[...,0]-c[0])))
    return d
def armor(p0):
    p=sym(p0); d=np.minimum(hel(p),shp(p)); l=cone(p,LG[1],LG[2],.17,.12); d=np.minimum(d,np.maximum(np.maximum(l,-l-.045),np.maximum(np.maximum(p[...,2]-1.3,.45-p[...,2]),p[...,1]-.0+.0))); d=su(d,np.maximum(ell(p,(.38,-.2,1.42),(.17,.14,.19)),-ell(p,(.38,-.14,1.42),(.14,.14,.17))),.03)
    f=cone(p,EL,WR,.16,.12); u=(A(*WR)-A(*EL)); u/=np.linalg.norm(u); h=(p-A(*EL))@u; d=np.minimum(d,np.maximum(np.maximum(f,-f-.04),np.maximum(.2-h,h-.62)))
    x,y,z=p[...,0],p[...,1],p[...,2]; return np.minimum(d,np.minimum(np.maximum(np.abs(np.hypot(x/.42,(y-.06)/.33)-1)*.35-.045,np.abs(z-2.68)-.09),ell(p,(0,-.3,2.68),(.15,.07,.15))))
SC,SN=A(1.32,-.42,2.72),A(.72,-.69,0)
def suv(p): q=p-SC; n=q@SN; x=q@A(.69,.72,0); return x,q[...,2],n
def shield(p):
    x,z,n=suv(p); r=np.hypot(x,z); m=n+.26*r*r-.16; d=np.maximum(r-.92,np.abs(m)-.045); d=np.minimum(d,np.maximum(np.abs(r-.9)-.07,np.abs(m)-.075)); d=np.minimum(d,ell(np.stack([x,z,m],-1),(0,0,.02),(.24,.24,.16)))
    a=np.arctan2(z,x); k=np.abs(((a/(np.pi/4))%1)-.5)*np.pi/4*r; return np.minimum(d,np.maximum(np.maximum(k-.075*(1-r/.85)-.02,np.abs(r-.52)-.3),np.abs(m-.045)-.025))
SW=A(-1.12,-.5,2.36)
BL=[(-.09,.3),(-.1,1.15),(-.2,1.55),(-.46,1.95),(-.6,2.35),(-.55,2.72),(-.3,2.5),(-.06,2.2),(.1,1.8),(.13,1.4),(.1,.3)]
def suv2(p): q=p-SW; return q[...,1],q[...,2],q[...,0]
def sword(p):
    y,z,x=suv2(p); b=poly(y,z,BL); d=np.maximum(b,np.abs(x)-.05*np.clip(-b/.09,.12,1)); d=np.maximum(d,-np.maximum(np.hypot(y+.02,z-2.02)-.055,-9)); q=np.stack([x,y,z],-1); d=np.minimum(d,cone(q,(0,0,-.3),(0,0,.3),.05,.055)); d=np.minimum(d,ell(q,(0,0,-.38),(.1,.1,.1)))
    return np.minimum(d,su(cone(q,(0,-.27,.36),(0,.27,.3),.06,.06),ell(q,(0,0,.33),(.09,.13,.1)),.05))
def runes(p):
    y,z,x=suv2(p); s=stroke(y,z,[(0,.6,0,.85),(0,.72,-.05,.66),(0,1.0,.05,1.12),(.05,1.12,-.04,1.22),(0,1.35,0,1.55),(0,1.45,.05,1.38),(-.08,1.72,-.2,1.86),(-.14,1.79,-.1,1.92)]); return np.maximum(s-.02,np.abs(x)-.062)
CL=[(A(x,-.32,2.62),A(x*1.25,-.42,2.62-L),w,.05,A(0,-1,.1),.05,.05) for x,L,w in ((-.12,1.3,.17),(.13,1.45,.17),(0,1.05,.16))]+[(A(x,.36,2.62),A(x*1.3,.55,2.62-L),w,.05,A(0,1,.1),.05,.05) for x,L,w in ((-.14,1.25,.18),(.12,1.05,.18),(0,1.4,.17))]+[(A(x*.4,.12,2.62),A(x*.56,.16,1.75),.17,.05,A(x,0,.1),.04,.05) for x in (1,-1)]
def cloth(p): return blades(p,CL,.03)
FL=[(A(0,-.1+.02*i,5.42-.05*abs(i-1)),A(0,y,z),w,.12,A(1,0,0),.015) for i,(y,z,w) in enumerate(((-.32,6.0,.18),(.12,6.35,.22),(.5,6.25,.2),(.92,5.95,.2),(1.12,5.5,.17)))]
def fire(p):   # султан из пламени и огонь в груди
    d=blades(p,FL,.1); d=su(d,cone(p,(0,-.3,5.5),(0,.5,5.3),.09,.1),.08); c=su(ell(p,(0,.0,3.32),(.2,.17,.2)),cone(p,(0,0,3.4),(.03,.02,3.78),.14,.02),.08); c=su(c,cone(p,(.1,0,3.38),(.17,.02,3.62),.09,.015),.04); return np.minimum(d,su(c,cone(p,(-.1,0,3.36),(-.18,.02,3.56),.09,.015),.04))
def eyes(p0): return ell(sym(p0),(.195,-.44,4.8),(.09,.07,.08))
def cbody(p0):
    c,N,ao,cv=paintbase(body,p0,C(216,198,162),C(244,232,202),C(150,120,96),C(255,250,230),C(92,64,50),(8,8,8),.3,1.3); p=sym(p0); c=mix(c,C(46,26,24),np.maximum(inside(ell(p,(.195,-.56,4.8),(.14,.17,.125),(0,-14,8)),.03),inside(ell(p,(.045,-.62,4.58),(.05,.12,.08),(0,14,0)),.02)))
    k=cracks(p0*1.9,4); c=mix(c,C(110,80,62),st(.05,.0,k)*.6*(noise(p0*2,9)>.55)); return mix(c,C(255,150,60),np.exp(-(np.linalg.norm(p-A(0,0,3.35),axis=-1)/.42)**2)*.55)
def bronze(f): 
    def g(p0): c,N,ao,cv=paintbase(f,p0,C(176,122,62),C(232,186,104),C(96,58,44),C(255,226,150),C(58,34,34),(6,6,6),.3,1.5); c=c*A(.9,.76,.6); return mix(c,C(84,150,126),st(.55,.75,noise(p0*3.2,21))*st(.95,.6,ao)*.6+st(.7,.85,noise(p0*3.2,21))*.35)
    return g
def cshield(p):
    c=bronze(shield)(p); x,z,n=suv(p); r=np.hypot(x,z); a=np.arctan2(z,x); k=np.abs(((a/(np.pi/4))%1)-.5)*np.pi/4*r; return mix(c,C(150,44,38)*(.8+.4*noise(p*5,2))[...,None],(r>.27)*(r<.8)*(k>.085*(1-r/.85)+.03)*.9)
def csword(p):
    y,z,x=suv2(p); b=poly(y,z,BL); c=mix(np.broadcast_to(C(120,124,136),p.shape).copy(),C(226,230,236),st(-.075,-.01,b)); c=c*(.8+.36*noise(p*A(4,9,5),5))[...,None]; c=mix(c,C(196,146,74),(z<.45)*1.); return mix(c,C(96,44,38),((z<.22)&(z>-.28))*1.)
def ccloth(p): t=along(p,CL); c=mix(np.broadcast_to(C(158,46,40),p.shape).copy(),C(84,28,34),st(.3,1,t)); c=mix(c,C(224,170,84),(np.abs(t-.16)<.05)*.9); return c*(.72+.45*noise(p*A(12,12,2.5),5))[...,None]
def cfire(p): z=p[...,2]; t=np.where(z>4.6,st(5.35,6.3,z),st(3.2,3.75,z)); return mix(mix(np.broadcast_to(C(255,226,120),p.shape).copy(),C(255,140,40),st(0,.55,t)),C(226,60,30),st(.5,1,t))
PARTS=[('Body',body,(-1.35,-.8,-.02),(1.35,.6,5.4),.027,7600,False,1024,cbody,.7,0),('JawBone',jawb,(-.45,-.75,4.05),(.45,.1,4.75),.016,420,False,128,lambda p: paintbase(jawb,p,C(216,198,162),C(244,232,202),C(150,120,96),C(255,250,230),C(92,64,50),(8,8,8),.3)[0],.7,0),('Armor',armor,(-1.3,-.8,.4),(1.3,.65,5.75),.024,2600,False,512,bronze(armor),.35,0),
 ('Shield',shield,(.4,-1.4,1.7),(2.2,.5,3.75),.024,900,False,256,cshield,.35,0),('Sword',sword,(-1.3,-1.2,1.85),(-.95,-.1,5.15),.016,700,False,128,csword,.3,0),('Cloth',cloth,(-.9,-.75,1.0),(.9,.85,2.85),.022,700,False,128,ccloth,.9,0),
 ('Runes',runes,(-1.25,-.85,2.8),(-1.0,-.35,4.4),.01,260,False,64,flat_((255,170,60)),.3,1.),('Fire',fire,(-.4,-.7,3.0),(.4,1.3,6.5),.024,800,False,128,cfire,.3,1.),('Eyes',eyes,(-.35,-.55,4.65),(.35,-.3,4.95),.01,160,False,64,flat_((255,200,70)),.3,1.)]
