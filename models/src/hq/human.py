# Люди: лицо, кисть, тело. Голова в своих единицах: подбородок z=-1, макушка z=+1, глаза на z=0, лицо смотрит в -y
from mats import *
EY,ER=A(.275,-.585,.0),.165
def lid(x,up=.074,lo=.058,tilt=.16): u=(x-.285)/.178; v=np.clip(1-u*u,0,1); return up*v**.75+tilt*(x-.285),-lo*v**.9+tilt*(x-.285)
def face(q,male=0.,nose=1.,ear=None,jaw=1.,smile=0.,brow=0.,thin=0.,up=.074,lo=.058,tilt=.16,open_=0.):
    """q уже отражена (x>=0). male 0..1: тяжелее надбровья, челюсть и шея."""
    m=male; d=ell(q,(0,.12,.27),(.7,.86,.75)); d=su(d,ell(q,(0,-.2,-.12),(.55-.05*thin,.55,.72)),.16)
    d=su(d,cone(q,(.40+.06*m-.05*thin,.0,-.45),(.10+.06*m,-.52,-.84),.15+.03*m,.115+.03*m),.16*jaw); d=su(d,ell(q,(0,-.60,-.85),(.14+.07*m,.125,.115+.02*m)),.12); d=su(d,ell(q,(.36,.02,-.42),(.17,.2,.2)),.14)     # челюсть, подбородок
    d=su(d,ell(q,(.37,-.45,-.2),(.17,.16,.12)),.12); d=su(d,chain(q,[(.06,-.7,.19-.03*m,.055+.03*m),(.27,-.67,.25-.05*m,.06+.035*m),(.5,-.47,.17-.03*m,.06+.02*m)],.05),.1)   # скула, надбровье
    d=ss(d,ell(q,(.285,-.79,.0),(.2,.155,.125),(0,-10*tilt/.16,0)),.09)                                                                      # глазница
    ny=.05*(nose-1); d=su(d,cone(q,(0,-.64,.15),(0,-.79-ny,-.24),.055+.015*m,.066+.02*m),.07); d=su(d,ell(q,(0,-.855-ny,-.27),(.072+.02*m,.075,.062+.01*m)),.05); d=su(d,ell(q,(.075+.015*m,-.775-ny*.6,-.295),(.052+.01*m,.075,.045)),.045); d=ss(d,ell(q,(.045,-.835-ny,-.345),(.028,.045,.022)),.018)   # нос
    d=su(d,ell(q,(0,-.6,-.52),(.27,.19,.2)),.1); cu=.10*smile
    bow=lambda x: -.475+.03*np.exp(-((x-.06)/.05)**2)-.012*np.exp(-(x/.03)**2)-.05*(x/.24)**2+cu*(x/.24)**2
    y=q[...,1]; x=q[...,0]; z=q[...,2]; zc=z-cu*(np.clip(x,0,.3)/.24)**2; qq=np.stack([x,y,zc],-1)
    u=chain(qq,[(0,-.795,-.487,.034),(.07,-.785,-.478,.038),(.15,-.725,-.50,.026),(.215,-.655,-.518,.011)],.03); l=chain(qq,[(0,-.775,-.572,.05),(.09,-.75,-.57,.045),(.155,-.695,-.550,.025),(.205,-.66,-.524,.01)],.03)
    d=su(d,u,.028); d=su(d,l,.028); d=ss(d,chain(qq,[(0,-.85,-.523,.012),(.1,-.80,-.524,.012),(.18,-.71,-.522,.010),(.222,-.655,-.516,.005)],.01),.018); d=ss(d,ell(q,(0,-.8,-.665),(.12,.05,.035)),.05); d=ss(d,cone(q,(0,-.87,-.39),(0,-.84,-.45),.018,.022),.03)   # губы, рот, ямки
    a,b=lid(x,up,lo,tilt); o=np.minimum(a-z,z-b)*.85; s=ell(q,EY,(ER+.03,)*3); L=np.maximum(np.maximum(s,o),y+.52); d=np.maximum(d,-np.maximum(ell(q,EY,(ER+.004,)*3),-9)); d=su(d,L,.022)                    # веки вокруг глазного яблока
    d=su(d,chain(q,[(.112,-.70,-.018,.012),(.19,-.752,lid(np.float64(.19),up,lo,tilt)[0]+.012,.017),(.285,-.765,lid(np.float64(.285),up,lo,tilt)[0]+.014,.019),(.38,-.735,lid(np.float64(.38),up,lo,tilt)[0]+.013,.019),(.475,-.655,lid(np.float64(.475),up,lo,tilt)[0]+.02,.012),(.52,-.60,tilt*.24+.045,.005)],.012),.012)   # край верхнего века с ресницами
    if ear=='human' or ear is None: e=su(ell(q,(.68,.1,-.08),(.06,.15,.22),(12,0,-18)),ell(q,(.66,.02,-.24),(.045,.07,.09)),.03); e=ss(e,ell(q,(.735,.05,-.05),(.05,.09,.14),(12,0,-18)),.03); d=su(d,e,.04)
    elif ear=='elf': d=su(d,elfear(q),.05)
    return d
def elfear(q,L=1.):
    a,b=A(.6,.04,-.1),A(1.12*L+.1,.42,.62*L); e=ribbons(q,[strip([a,(a+b)/2+A(.06,-.05,-.03),b],A(.35,-1,.1),.2,.055,'leaf',7)],0); i=ribbons(q,[strip([a+A(.06,-.05,.03),(a+b)/2+A(.05,-.1,.0),a+(b-a)*.86+A(0,-.04,0)],A(.35,-1,.1),.115,.045,'leaf',7)],0); return ss(e,i,.03)
def eyeball(q): return ell(q,EY,(ER,ER,ER))
def cut(q): return np.maximum(eyeball(q),q[...,1]+.60)   # видна только передняя часть
def paint_eye(q,iris=(70,200,120),ring=(16,60,40),glow=.5,look=(0,.0),r=.098,white=(240,236,230),slit=False):
    """Глаз: белок, радужка с лучами, зрачок, блик."""
    x=q[:,0]-.285-look[0]; z=q[:,2]-.012-look[1]; R_=np.hypot(x,z); a=np.arctan2(z,x); c=np.broadcast_to(C(*white),q.shape)*(1-.45*st(.0,.10,q[:,2]))[:,None]; c=mix(c,C(200,120,110),st(.12,.17,np.abs(x))*.5)
    k=st(r+.006,r-.006,R_); ray=.75+.5*noise(np.stack([a*6,R_*30,a*0],-1),4); I=mix(np.broadcast_to(C(*iris),q.shape)*ray[:,None],C(*ring),st(r*.62,r*.98,R_)); I=I+(1-I)*(st(.02,-.06,z)*.35)[:,None]; c=mix(c,I,k); pu=st(r*.43,r*.36,np.hypot(x*(3 if slit else 1),z*(.7 if slit else 1))); c=mix(c,C(10,10,14),pu); hl=st(.026,.018,np.hypot(x+.032,z-.036)); c=mix(c,C(255,255,255),hl)
    return c,np.full(len(q),.08),np.zeros(len(q)),np.clip(k*(1-pu)*glow+hl*.6,0,1)
def makeup(c,ro,q,lip=(196,92,88),shadow=(120,62,70),brow=(120,76,40),blush=(226,110,96),kb=.35,lash=(26,16,18),male=0.,browz=0.,up=.074,lo=.058,tilt=.16,smile=0.,kl=.85,browt=1.):
    x,y,z=q.T; f=st(-.3,-.45,y)*(np.abs(z)<1); cu=.10*smile*(np.clip(x,0,.3)/.24)**2; zz=z-cu
    a,b=lid(x,up,lo,tilt); inx=st(.09,.12,x)*st(.56,.5,x); c=mix(c,C(*shadow),f*inx*st(a+.13,a+.02,z)*st(b-.05,b-.0,z)*.5); c=mix(c,C(*lash),f*st(.095,.12,x)*st(.545,.5,x)*np.exp(-((z-a-.012)/.02)**2)*st(-.55,-.6,y)*.95); c=mix(c,C(*lash),f*st(.16,.3,x)*st(.5,.46,x)*np.exp(-((z-b+.008)/.012)**2)*.6)
    bz=.185+.12*np.sin(np.clip((x-.07)/.5,0,1)*2.2)*(1-.4*male)-.02*male+browz; bw=(.03+.018*male)*browt*(1-.65*st(.25,.56,x)); hair=.55+.6*noise(np.stack([x*55-z*40,z*14+x*8,y*0],-1),4); c=mix(c,C(*brow),f*st(.075,.1,x)*st(.57,.5,x)*np.exp(-((z-bz)/bw)**2)*np.clip(hair,0,1))
    c=mix(c,C(*blush),kb*np.exp(-(np.linalg.norm(q-A(.4,-.55,-.24),axis=1)/.17)**2)); c=mix(c,C(*blush),kb*.6*np.exp(-(np.linalg.norm(q-A(0,-.92,-.27),axis=1)/.09)**2))
    ul=-.452+.022*np.exp(-((x-.06)/.045)**2)-.055*(x/.22)**2; ll=-.628+.10*(x/.22)**2; L=f*st(.225,.19,x)*st(ul+.012,ul-.006,zz)*st(ll-.012,ll+.008,zz)*st(-.6,-.64,y); c=mix(c,C(*lip),L*kl); c=mix(c,C(60,20,26),f*st(.24,.215,x)*np.exp(-((zz+.525-.008*(x/.22)**2)/.011)**2)*.8); ro=ro+(.32-ro)*L*.8
    c=mix(c,C(70,26,26),f*st(1.35,.75,np.linalg.norm((q-A(.045,-.85,-.345))/A(.03,.05,.024),axis=1))*.8); return c,ro
def frame(d,n):   # оси кисти: вдоль пальцев, нормаль ладони, поперёк
    d=A(*d)/np.linalg.norm(d); n=A(*n)-d*(A(*n)@d); n/=np.linalg.norm(n); return np.stack([np.cross(d,n),n,d],1)
def hand(p,at,down,palm,s=1.,curl=(20,30,20),thumb=(35,30),spread=4,thick=1.,flip=1,claw=0.,n=4):
    """Кисть: at запястье, down куда смотрят пальцы, palm куда смотрит ладонь, curl сгибы трёх суставов в градусах. Большой палец на стороне +x*flip."""
    M_=frame(down,palm); q=(p-A(*at))@M_/s; q=q*A(flip,1,1); t=thick; m=np.all(np.abs(q-A(0,0,.5))<1.3,axis=-1); d=np.full(p.shape[:-1],9.)
    if not m.any(): return d
    q=q[m]; h=cone(q,(0,0,-.08),(0,0,.12),.15*t,.15*t); h=su(h,ell(q,(.0,-.01,.3),(.235*t,.105*t,.27)),.08); h=su(h,ell(q,(.13,.07,.22),(.1*t,.09*t,.18),(0,-14,0)),.05); h=su(h,ell(q,(-.14,.06,.25),(.08*t,.07*t,.18)),.05); w=.47/n
    for i in range(n):
        x0=(.165-(.33/(n-1))*i); L=(.23,.255,.24,.19)[i] if n==4 else .25; a=0; P_=A(x0,-.0,.5-.05*abs(i-1.2)); r=(.058-.004*(i==3))*t*(4/n)**.6; f=None; h=su(h,ell(q,P_-A(0,.03,0),(r*1.12,r*1.15,r*1.3)),.035); sx=np.radians((1.2-i)*spread)
        for k,(c,l) in enumerate(zip(curl,(1,.72,.62))):
            a+=c; e=P_+A(sin(sx)*cos(radians(a)),sin(radians(a)),cos(radians(a))*cos(sx))*L*l; r1=r*(1-.13*(k+1)) if not(claw and k==2) else r*.25; g=cone(q,P_,e,r*(1-.1*k),r1); f=g if f is None else su(f,g,.018); f=su(f,ell(q,P_,(r*(1.08-.1*k),)*3),.012); P_=e
        h=su(h,f,.022)
    P_=A(.17,.03,.12); a0=np.radians(thumb[0]); e=P_+A(cos(a0)*.8,sin(a0)*.65,.75)*.25; g=cone(q,P_,e,.085*t,.066*t); b=np.radians(thumb[0]+thumb[1]); e2=e+A(cos(b)*.55,sin(b),.55)*.2; g=su(g,cone(q,e,e2,.064*t,.05*t),.02); h=su(h,g,.05); d[m]=h*s; return d
def limb(p,pts,k=.08): return chain(p,pts,k)
def body(p,SH,EL,WR,hip,knee,ank,neck,r=1.,male=0.,waist=1.,bust=1.,fem=1.,arm=1.,leg=1.,yb=0.,only='tal'):
    """Тело без кистей и стоп. Опорные точки: плечо, локоть, запястье, бедро, колено, щиколотка, основание шеи (0,y,z). r общая толщина."""
    SH,EL,WR,hip,knee,ank,neck=[A(*v) for v in (SH,EL,WR,hip,knee,ank,neck)]; zs,zh=SH[2],hip[2]; T=zs-zh; w=SH[0]; y0=yb; Z=lambda t: zh+T*t; m=male
    d=np.full(p.shape[:-1],9.)
    if 't' in only:
        d=ell(p,(0,y0+.04,Z(.10)),(w*(.70+.04*fem),w*.50,T*.19)); d=su(d,ell(p,(w*.36,y0+.14*r,Z(.02)),(w*.36,w*.36,T*.15)),.09)          # таз, ягодицы
        d=su(d,cone(p,(0,y0,Z(.2)),(0,y0-.02,Z(.52)),w*(.52+.12*m)*waist,w*(.50+.14*m)*waist),.12); d=su(d,ell(p,(0,y0,Z(.76)),(w*(.72+.12*m),w*(.52+.08*m),T*.30)),.12)    # талия, рёбра
        d=su(d,cone(p,(.03,y0+.0,Z(1.03)),(w*.95,SH[1],zs+.01),w*.23,w*.22),.10); d=su(d,ell(p,(w*.40,y0+.12,Z(.80)),(w*.34,w*.24,T*.24)),.10)                       # трапеция, лопатки
        if m<.6: d=su(d,ell(p,(w*.33,y0-w*.42,Z(.66)),(w*.29*bust,w*.27*bust,w*.28*bust)),.06)
        else: d=su(d,ell(p,(w*.40,y0-w*.42,Z(.76)),(w*.40,w*.20,T*.15),(0,8,0)),.05)
        d=su(d,cone(p,(.03,y0-w*.36,Z(.975)),(w*.86,SH[1]-.04,zs+.07*r),.028*r,.03*r),.05); d=ss(d,cone(p,(0,y0-w*.62,Z(.62)),(0,y0-w*.60,Z(.90)),.02*r,.02*r),.06)      # ключица, грудина
        if m>.3:
            for i in range(3): d=su(d,ell(p,(w*.17,y0-w*.56*waist,Z(.50-.12*i)),(w*.16,w*.12,T*.058)),.035*m)
            d=ss(d,cone(p,(0,y0-w*.72*waist,Z(.2)),(0,y0-w*.7*waist,Z(.62)),.015,.015),.05)
        d=su(d,cone(p,neck,neck+A(0,-.05*r,.32*r),(.17+.07*m)*r,(.145+.06*m)*r),.10)
    a=r*arm*(1+.35*m); u=EL-SH; f=WR-EL; g=su(cone(p,SH,EL,.145*a,.10*a),cone(p,EL,WR,.10*a,.066*a),.05); g=su(g,ell(p,SH+u*.10+A(.02,0,.0),(.17*a,.17*a,.2*a)),.07); fr=lambda c,o,l,rr: cone(p,c+o,c+o+l,rr,rr*.7)
    g=su(g,fr(SH+u*.38,A(0,-.045*a,0),u*.32,.095*a*(1+.25*m)),.06); g=su(g,fr(SH+u*.32,A(0,.05*a,0),u*.34,.085*a),.06); g=su(g,fr(EL+f*.10,A(.02*a,.01,0),f*.42,.092*a),.05); d0=d; d=su(d,g,.08)                                      # дельта, бицепс, трицепс, предплечье
    if 'a' not in only: d=np.full(p.shape[:-1],9.) if 't' not in only else d0
    if 'l' not in only: return d
    b=r*leg*(1+.18*m); u=knee-hip; f=ank-knee; g=cone(p,hip,knee,.26*b,.145*b); g=su(g,cone(p,hip+u*.12+A(0,-.06*b,0),hip+u*.75+A(0,-.05*b,0),.17*b,.11*b),.08); g=su(g,ell(p,knee+A(0,-.045*b,0),(.10*b,.08*b,.12*b)),.05); g=su(g,cone(p,knee,ank,.13*b,.075*b),.07); g=su(g,cone(p,knee+f*.12+A(.01,.075*b,0),knee+f*.48+A(0,.05*b,0),.12*b,.07*b),.07); g=su(g,cone(p,knee+f*.05+A(-.03,.05*b,0),knee+f*.40+A(-.02,.05*b,0),.09*b,.06*b),.06)
    return su(d,g,.09)
def foot(p,ank,toe=(.03,-.46),s=1.,h=.0): a=A(*ank); d=ell(p,(a[0],a[1]+.06*s,.10*s+h*.5),(.095*s,.12*s,.10*s)); d=su(d,cone(p,(a[0],a[1]-.02,.15*s+h*.4),(a[0]+toe[0]*.7,a[1]+toe[1]*.65,.08*s),.095*s,.075*s),.06); d=su(d,ell(p,(a[0]+toe[0],a[1]+toe[1],.06*s),(.115*s,.16*s,.06*s)),.06); return su(d,cone(p,(a[0],a[1],.36*s),(a[0],a[1]+.01,.14*s),.08*s,.085*s),.05)
def onskull(a,e,lift=.0): a,e=np.radians(a),np.radians(e); return A(.72*sin(a)*cos(e),.12-.90*cos(a)*cos(e),.27+.79*sin(e))*A(1+lift,1+lift,1+lift)-A(0,.12*lift,.27*lift)   # a: 0 лицо, 90 ухо, 180 затылок; e: высота
def part_at(y,lift=0.): return A(.02,y,.27+.79*np.sqrt(max(1-((y-.12)/.9)**2,.02))+lift)   # точка на проборе
def out_of(v): v=A(*v)-A(0,.12,.27); return v/np.linalg.norm(v)
def long_hair(H,seed=7,layers=((9,.05),(8,.13)),w=.135,T=.055,L=(-.62,-1.45,-2.35),spread=1.,back=1.,m=20):
    """Длинные волосы от пробора за уши и по спине. H переводит из единиц головы."""
    o=[]; g=np.random.RandomState(seed)
    for j,(n,l) in enumerate(layers):
        for i in range(n):
            t=(i+.5*j)/(n-1+.5*j); a1=78+88*t; q=g.uniform(-.04,.04); s_=(.74-.62*t)*spread; r=[part_at(-.62+1.25*t,l*.4),onskull(40+112*t,62-6*t,l+.01),onskull(62+100*t,32,l+.02),onskull(a1,8-8*t,l+.02)]; N=[out_of(v) for v in r]
            r+=[(s_+.02+q,(.66+.36*t)*back,L[0]),(s_*.92+q,(.86+.26*t)*back,L[1]),(s_*.84+q*2,(1.02+.18*t)*back,L[2]-.35*g.rand())]; N+=[A(.8*sin(radians(a1)),-cos(radians(a1)),.1)]*3; o.append(strip([H(v) for v in r],N,w,T,'lock',m))
    r=[onskull(5,34),onskull(7,58,.15),onskull(16,84,.19),onskull(172,64,.17),onskull(172,38,.12),onskull(172,14,.08)]; o.append(strip([H(v) for v in r],[out_of(v) for v in r],w*.85,T,'lock',m))   # прядь поверх пробора: закрывает корни остальных
    return o
def cap(q,line=lambda x:.0,off=0.): return np.maximum(ell(q,(0,.12,.27),(.72+off,.90+off,.79+off)),-(q[...,1]*.80+q[...,2]*.60+.10+line(q[...,0])))   # волосы у корней, спереди открыт лоб
LV=lambda P,n,w,T=.028,o='leaf': strip(P,n,w,T,o,8)
def skirt(rows,yc=.03,flare=.2,front=.28,seed=2,T=.028,o='leaf',down=1.):   # юбка из лепестков: (сколько на половину, высота, радиусы, длина, ширина, сдвиг)
    L=[]; g=np.random.RandomState(seed)
    for n,z,r,l,w,ph in rows:
        for i in range(n):
            a=min(np.pi*(i+ph)/n,np.pi-.02); a=.12 if i+ph<.45 else a; c=A(sin(a),-cos(a),0); q=lambda e,h: A(c[0]*(r[0]+e),c[1]*(r[1]+e)+yc,z-h*down); l_=l*g.uniform(.9,1.1)*(1-front*np.exp(-(a/.5)**2)); L.append(LV([q(-.02,0),q(flare*.85,l_*.45),q(flare,l_)],c+A(0,0,.25),w,T,o))
    return L
def leafc(items,a,b,d,k=.55):   # лист или лепесток: от корня к кончику, у части кончики другого цвета
    def f(V):
        _,t,x,i=nearest(V,items); r=np.random.default_rng(9).random(900)[i]; c=mix(np.broadcast_to(C(*a),V.shape).copy(),C(*b),np.clip(st(.0,.8,t)*.8+.5*(r-.5),0,1)); return mix(c,C(*d),st(.72,1.,t)*(.35+.65*(r>k)))
    return f
def fist(p,WR,shaft,s=.5,out=.075,curl=(58,66,48),yo=.15,thick=1.): x,y,z=shaft; at=(x+out,y+yo*s/.5,z+.03); return su(cone(p,WR,at,.13*s,.15*s),hand(p,at,(.12,-1,-.05),(-1,-.12,0),s,curl,(40,55),flip=-1,thick=thick),.04)   # кулак вокруг древка, стоящего прямо
def dress(face_at,lipz=0.):   # лицо поверх кожи; face_at: точка -> единицы головы
    def f(V,c,r,**k): q=face_at(V); h=st(-1.25,-1.12,q[:,2]); a,b=makeup(c,r,q,**k); return mix(c,a,h),r+(b-r)*h
    return f
EYES=lambda HC,U,lay=(255,255,255),**k: part('Eyes',lambda p:cut((sym(p)-HC)/U)*U,tuple(HC+U*A(-.6,-.86,-.28)),tuple(HC+U*A(.6,-.5,.28)),.0042,160,lay,(None,plain(.1)),post=lambda V,c,r,m,e:paint_eye((sym(V)-HC)/U,**k))
# --- доспехи и перья
def plate(d,r,off=.045,rim=.02,rw=.03): return su(np.maximum(d-off,r),np.maximum(np.abs(d-off)-rim,np.abs(r+rw)-rw),.012)   # лист поверх тела d в области r<0 с валиком по краю
def rimof(d,r,off=.045,rim=.02,rw=.03): return np.maximum(np.abs(d-off)-rim,np.abs(r+rw)-rw)
def lames(d,u,u0,u1,n,off=.04,fl=.03,s=1,k=1.): t=np.clip((u-u0)/(u1-u0),0,1-1e-6)*n; f=t-np.floor(t); return np.maximum(d-off-fl*(f if s>0 else 1-f),np.maximum(u0-u,u-u1)*k)   # пластины внахлёст
def along_(p,a,b): a,b=A(*a),A(*b); f=b-a; return ((p-a)@f)/(f@f)
def quills(FE,k=1.,T=.03,o='feather',m=8,tilt=0.):   # старые клинья (blade) -> перья; tilt: наклон черепицей, чтобы соседние не врезались
    r=[]
    for a,b,w,t,n,*q in FE: n=A(*n)/np.linalg.norm(n); c=q[1] if len(q)>1 else 0; u=A(*b)-A(*a); u/=np.linalg.norm(u); n=n+tilt*np.cross(u,n); r.append(strip([a,(A(*a)+A(*b))/2+n*c*.25,A(*b)+n*c],n,w*k,T,o,m))
    return r
def wing2(FE,arm,tris,h,lo,hi,col,cov=(1,.2,-.5),T=.018,k=1.,ro=.6,cr=.10,em=0.,tilt=.17,root=.9,names=('WingL','WingR')):   # пара крыльев: перья и рука, укрытая мелкими перьями. col(t,ряд)->цвет
    Lm=max(np.linalg.norm(A(*q[1])-A(*q[0])) for q in FE); FE=[(q[0],q[1],q[2],q[3],q[4],q[5],q[6]*(np.linalg.norm(A(*q[1])-A(*q[0]))/Lm)**2) for q in FE]; QL=quills(FE,k,T,tilt=tilt);   # изгиб по длине: короткие перья не протыкают длинные
    n=len(QL); QR=mirror(QL)[n:]; out=[]; M_=A(-1,1,1)
    for nm,Q,s in ((names[0],QL,1),(names[1],QR,-1)):
        am=lambda p,s=s: chain(p*A(s,1,1),arm,.08)
        def base(V,Q=Q,am=am): d,t,x,i=nearest(V,Q); return mix(col(t,i,x),col(t*0+.12,i*0,x),st(.05,.0,am(V)))
        l,u=(lo,hi) if s>0 else ((-hi[0],lo[1],lo[2]),(-lo[0],hi[1],hi[2]))
        out.append(part(nm,am,l,u,h,tris,base,(None,strips(Q,kind='feather',f=46,amp=.007,ro=ro,root=root,var=.14,kd=.25)),(lambda V,am=am:st(.07,.02,am(V)),feather(r=cr,amp=.045,flow=const(cov[0]*s,*cov[1:]))),post=(lambda V,c,r,m,e,Q=Q:(lambda d,t,x,i:em(V,c,r,m,e,t,i))(*nearest(V,Q))) if callable(em) else (lambda V,c,r,m,e:(c,r,m,e+em*(c@A(.5,.4,.1))**2)) if em else None,strips=Q))
    return out
def birdleg(p,kn,an,s=1.,spread=(-34,0,34,180)):   # голень, пальцы с суставами, когти
    d=chain(p,[(*kn,.135*s),(*(A(*kn)*.4+A(*an)*.6),.10*s),(*an,.115*s)],.05); o=A(*an)
    for a in spread:
        u=A(sin(radians(a)),-cos(radians(a)),0); k=.46*s if a!=180 else .32*s; P=[o,o+u*k*.5+A(0,0,.02*s),o+u*k-A(0,0,.06*s),o+u*(k+.18*s)-A(0,0,.2*s)]; d=su(d,chain(p,[(*q,r*s) for q,r in zip(P,(.115,.095,.09,.07))],.03),.04)
        for q in P[1:3]: d=su(d,ell(p,q+A(0,0,.02*s),(.105*s,)*3),.03)
    return d
def birdclaws(p,an,s=1.,spread=(-34,0,34,180)):
    d=np.full(p.shape[:-1],9.); o=A(*an)
    for a in spread: u=A(sin(radians(a)),-cos(radians(a)),0); k=.46*s if a!=180 else .32*s; d=np.minimum(d,chain(p,[(*(o+u*(k+.15*s)-A(0,0,.16*s)),.078*s),(*(o+u*(k+.27*s)-A(0,0,.32*s)),.055*s),(*(o+u*(k+.22*s)-A(0,0,.52*s)),.008)],.03))
    return d
# --- звери
def flesh(d,p,P,k=.05,back=1.):   # мышцы, сухожилие и суставы ноги по её опорным точкам (x,y,z,r) сверху вниз
    a,b,c=[A(*q[:3]) for q in P[:3]]; ra,rb,rc=[q[3] for q in P[:3]]; u=b-a; o=A(1,0,0)
    d=su(d,cone(p,a+u*.05+o*ra*.52+A(0,-ra*.38,0),a+u*.88+o*rb*.38+A(0,-rb*.35,0),ra*.52,rb*.62),k); d=su(d,cone(p,a+u*.12+o*ra*.5+A(0,ra*.48,0),a+u*.9+o*rb*.3+A(0,rb*.45,0),ra*.48,rb*.55),k)
    d=su(d,ell(p,c+A(0,-rc*.25,0),(rc*1.05,rc*1.05,rc*1.25)),k*.8); return su(d,cone(p,b+A(0,rb*.75*back,0),c+A(0,rc*.85*back,rc*.4),rb*.36,rc*.34),k*.8)
def beye(h,c,r,rot=(0,0,0),ax=(1,2),iris=(255,180,40),ring=(120,50,10),glow=.5,slit=0.,k=.98,white=(26,18,16),pup=.42,look=None):   # глаз зверя: радужка на всём видимом, зрачок, блик. ax: оси, вдоль которых лежит глаз
    r=A(*r); M_=R(rot) if any(rot) else np.eye(3)
    def f(V,c0,ro,m,e):
        q=(h(sym(V))-A(*c))@M_; a,b=q[:,ax[0]],q[:,ax[1]]; s=r[ax[1]]*k
        if look: n=A(*look)/np.linalg.norm(look); u=np.cross(n,A(0,0,1)); u/=np.linalg.norm(u); q=h(sym(V))-A(*c); a,b=q@u,q@np.cross(u,n)   # куда смотрит глаз
        d=np.hypot(a,b)/s; t=np.arctan2(b,a); ray=.72+.5*noise(np.stack([t*5,d*4,t*0],-1),4); I=mix(np.broadcast_to(C(*iris),V.shape)*ray[:,None],C(*ring),st(.6,1.,d)); I=I+(1-I)*(st(.2,-.7,b/s)*.3)[:,None]
        c1=mix(np.broadcast_to(C(*white),V.shape).copy(),I,st(1.06,.98,d)); pd=np.hypot(a*(1+2.2*slit),b*(1-.35*slit))/s; pu=st(pup+.05,pup-.04,pd); c1=mix(c1,C(8,6,10),pu); hl=st(.24,.14,np.hypot(a/s+.3,b/s-.36)); return mix(c1,C(255,255,255),hl),np.full(len(V),.07),m*0,np.clip(st(1.05,.95,d)*(1-pu)*glow+hl*.6,0,1)
    return f
def runeglow(cb,t,k=.8):   # что в старой покраске светилось, светится по-настоящему. t(цвет)->0..1
    def f(V,c,r,m,e): b=cb(V); w=t(b); return mix(c,np.clip(b*1.1,0,1),w),r-.15*w,m*(1-w),np.maximum(e,w*k)
    return f
def then(*fs):   # несколько росписей подряд
    def f(V,c,r,m,e):
        for g in fs: c,r,m,e=g(V,c,r,m,e)
        return c,r,m,e
    return f
def tufts_(L,k=1.,T=.04,o='lock',seg=3,tilt=.12,m=7,both=True):   # старые клочья -> ленты; те, что сбоку, отражаем
    q=quills(L,k,T,o,m,tilt); q=[s for s in q]; 
    if both: q=[s for s in q if abs(s['P'][:,0]).max()<.03]+mirror([s for s in q if abs(s['P'][:,0]).max()>=.03])
    for s in q: s['seg']=seg
    return q
def on(items,a=.02): return lambda V: st(a,.0,nearest(V,items)[0])
