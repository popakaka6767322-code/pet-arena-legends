# Скелет и движения грозового грифона: он всегда в воздухе, на землю падает только при поражении
from rigkit import *
from griffin import ARM,FE
B={'Hips':(None,(0,1.7,2.9),(0,.8,2.95)),'Spine':('Hips',(0,.8,2.95),(0,-.35,3.0)),'Chest':('Spine',(0,-.35,3.0),(0,-1.05,3.4)),'Neck':('Chest',(0,-1.05,3.4),(0,-1.7,4.35)),'Head':('Neck',(0,-1.7,4.35),(0,-3.0,4.6)),
 'Tail1':('Hips',(0,2.2,2.95),(0,2.8,2.6)),'Tail2':('Tail1',(0,2.8,2.6),(0,3.3,2.05)),'Tail3':('Tail2',(0,3.3,2.05),(0,4.3,2.05))}
for s,x in (('L',1),('R',-1)):
    a=[tuple(q*A(x,1,1)) for q in ARM]; B['WingA'+s]=('Chest',a[0],a[1]); B['WingB'+s]=('WingA'+s,a[1],a[2]); B['WingC'+s]=('WingB'+s,a[2],(a[2][0]+1.1*x,a[2][1]+.6,a[2][2]+1.2))
UP=3.0   # высота полёта над землёй
class Gr(Quad):
    def flap(s,p,top=-22,low=70,fold=26):
        """Взмах: вниз крыло идёт раскрытым, вверх сложенным и отведённым назад."""
        c=cos(2*np.pi*p); d=max(0,sin(2*np.pi*(p-.03))); u=max(0,-sin(2*np.pi*(p-.03))); d2=max(0,sin(2*np.pi*(p-.1))); u2=max(0,-sin(2*np.pi*(p-.1)))
        return s.wings((top+low)/2+(top-low)/2*c,4-12*d+fold*u,4-16*d2+fold*1.1*u2,14*u-8*d)
    def legs(s,z,f,b,i=0):   # f, b: (назад, выше, стопа, пальцы) относительно высоты тела
        return {k+q:(v[0]+(.12*i if q=='L' else -.12*i),z+v[1]+(.1*i if q=='L' else -.1*i),v[2],v[3]) for k,v in (('F',f),('B',b)) for q in 'LR'}
    def hover(s,t,n=3):   # висит на месте: корпус поднят, лапы свисают
        b=-.17*sin(2*np.pi*n*t); w=S_(n*t,1,-.1)
        return (dict(Hips=-24+2*w,Spine=-5-1.5*w,Chest=-3-1.5*w,Neck=(17+2*w,0,2*S_(t)),Head=(17-1*w,0,4*S_(t,1,-.1)),Tail1=(6+4*w,0,6*S_(t)),Tail2=(12+5*S_(n*t,1,-.25),0,9*S_(t,1,-.12)),Tail3=(10+6*S_(n*t,1,-.4),0,12*S_(t,1,-.25)),**s.flap(n*t)),
            A(.06*S_(t),0,UP+b),s.legs(UP+b,(.1,1.15,28,48),(.15,-.12,30,42),.8+.3*S_(t)))
    def idle(s,t): return s.solve(*s.hover(t))
    def walk(s,t):   # неторопливый полёт
        b=-.2*sin(2*np.pi*t); w=S_(t,1,-.1)
        return s.solve(dict(Hips=-9+2*w,Spine=-2-1.5*w,Chest=-2-2*w,Neck=26+3*w,Head=-9-1*w,Tail1=20+5*w,Tail2=16+7*S_(t,1,-.25),Tail3=8+9*S_(t,1,-.4),**s.flap(t,-20,72)),A(0,0,UP+b),s.legs(UP+b,(.45,.95,60,85),(1.25,.5,55,75),.7))
    def run(s,t):   # два мощных взмаха и скольжение на раскрытых крыльях
        g=st(.6,.7,t)*st(1.,.9,t); p=t/.62 if t<.62 else 1; f=s.flap(2*p,-24,80,32); w=s.wings(40+4*S_(t*3),-6,-10,-4); fl={k:tuple(A(*f[k])*(1-g)+A(*w[k])*g) for k in f}; e=1-g; v=S_(2*p,1,-.1)*e; b=-.22*S_(2*p)*e-.3*g+.15*S_(t)
        return s.solve(dict(Hips=(3+2*v+3*g,5*S_(t)*g,0),Spine=1-1.5*v,Chest=2-2*v,Neck=40+3*v,Head=-36-1*v,Tail1=30+5*v,Tail2=22+7*S_(2*p,1,-.25)*e,Tail3=4+9*S_(2*p,1,-.4)*e,**fl),A(0,0,UP+b),s.legs(UP+b,(.75,1.0,95,120),(1.9,1.25,80,100),.6))
    def hit(s,t):   # отбросило в воздухе, выровнялся
        k=lambda *v: key(t,(0,.2,.5,1),v); L,m,f=s.hover(0); a=k(0,1,.45,0); z=k(0,-.45,-.25,0); dy=k(0,.7,.45,0); W=s.wings(-4,-18,-22,10)
        for n,d in dict(Hips=(-15,8,-6),Chest=(-8,6,-4),Neck=(-22,0,-14),Head=(-12,10,-16),Tail1=(-22,0,8),Tail2=(-18,0,12),Tail3=(-14,0,14)).items(): L[n]=tuple(A(*(*np.atleast_1d(L[n]),0,0)[:3])+a*A(*d))
        for n in W: L[n]=tuple((1-a)*A(*L[n])+a*A(*W[n]))
        return s.solve(L,m+A(0,dy,z),{n:(v[0]+dy-.5*a*(n[0]=='F'),v[1]+z+.35*a,v[2]-20*a,v[3]-25*a) for n,v in f.items()})
    def faint(s,t):   # крылья обмякли, упал с высоты, остался лежать
        s.solve=lambda *q:q; L,m,f=Quad.faint(s,st(.3,1,t)*.45+.55); del s.solve; H,mh,fh=s.hover(0); u=min(1,t/.42); w=st(.2,1,u); z=UP*(1-u*u); J=.22*max(0,sin(np.pi*np.clip((t-.42)/.16,0,1))); v=lambda q: A(*(*np.atleast_1d(q),0,0)[:3])
        W=s.wings(*(key(t,(0,.2,.4,.55,.7,1),q) for q in ((-22,-34,-40,38,44,44),(4,-16,-22,18,14,14),(4,-22,-30,10,4,4),(0,8,10,12,12,12)))); L={n:tuple(v(H.get(n,0))*(1-w)+v(L.get(n,0))*w) for n in {**H,**L}}; e=st(.1,0,t); L.update({n:tuple(A(*W[n])*(1-e)+A(*H[n])*e) for n in W})
        k=-26*sin(np.pi*u)*(u<1); L['Hips']=tuple(A(*L['Hips'])+A(0,k,0)); M=lambda a,b: a*(1-w)+b*w
        return s.solve(L,A(M(mh[0],m[0]),M(mh[1],m[1]),M(mh[2]-UP,m[2])+z+J),{n:(M(fh[n][0],f[n][0]),M(fh[n][1]-UP,f[n][1])+z+J,M(fh[n][2],f[n][2]),M(fh[n][3],f[n][3])) for n in f})
    def wings(s,a,b,c,sweep=0): return {'Wing%s%s'%(k,q):(sw*0,x*v,-x*sw) for q,x in (('L',1),('R',-1)) for k,v,sw in (('A',a,sweep),('B',b,0),('C',c,0))}   # плюс опускает крыло, sweep отводит назад
    def extra(s,kind,t):
        return {}   # крылья при падении считает faint
Q=Gr(B,[(.6,-.8,2.85),(.72,-.5,1.85),(.74,-1.0,.95),(.74,-.9,.32),(.74,-1.7,.1)],[(.52,1.55,2.75),(.74,1.1,1.8),(.72,2.1,1.08),(.73,1.92,.3),(.73,1.2,.12)],{'F':[(-1.0,-.32),(.45,-.32)],'B':[(-.85,-.3),(.25,-.3)]},
 dict(Hips=.72,Spine=.7,Chest=.88,Neck=.6,Head=.62,Tail1=.2,Tail2=.14,Tail3=.18,FUp=.48,FLow=.3,FFoot=.22,FPaw=.24,BUp=.55,BLow=.36,BFoot=.25,BPaw=.26),(3.35,2.5),(.3,-.1),(.6,.95),1.35,
 hop=.26,flex=.8,neck=.8,mf=-.1,fall=dict(drop=1.33,neck=40,head=14,ff=-34,bf=-52,fy=-.7,by=-.35,tail=-14,tip=14))
BONES,weights,SMOOTH=Q.BONES,Q.weights,6
def fix(V,W,names): return W
def bind(o,v,near,inv,names):
    if o in('Eyes','Crest'): return np.tile(one(names,'Head'),(len(v),1))
    if o[:4]=='Wing':   # перо целиком держится за своё место на крыле
        s='L' if v[:,0].mean()>0 else 'R'; q=v*A(1 if s=='L' else -1,1,1); D=np.stack([blade(q,*it) for it in FE]); arm=chain(q,[(*ARM[0],.3),(*ARM[1],.2),(*ARM[2],.13)],.1); r=np.where((arm<D.min(0))[:,None],q,np.stack([it[0] for it in FE])[D.argmin(0)])
        pos=[]                                                       # место вдоль крыла: 0 плечо, 1 локоть, 2 кисть
        for x in r: pos.append(min(((np.linalg.norm(x-(ARM[j]+(ARM[j+1]-ARM[j])*k)),j+k) for j in (0,1) for k in np.linspace(0,1,11)))[1])
        e=np.array(pos); w=np.zeros((len(v),len(names))); b=st(.8,1.2,e); c=st(1.7,2.0,e); ch=.6*st(.25,0,e)*(np.linalg.norm(q-ARM[0],axis=1)<.45)
        w[:,names.index('WingA'+s)]=(1-b)*(1-ch); w[:,names.index('Chest')]=ch*(1-b); w[:,names.index('WingB'+s)]=b*(1-c); w[:,names.index('WingC'+s)]=b*c; return w
    H=np.array([BONES[n][1] for n in names]); T=np.array([BONES[n][2] for n in names]); W=weights(v,names,H,T); lg=np.array([n[0]=='F' and Q.leg(n) for n in names]); r=np.zeros((len(v),len(names)))
    for i in range(inv.max()+1):
        m=inv==i; c=v[m].mean(0)
        if c[2]>3: r[m]=one(names,'Head')
        elif c[1]>.4: r[m]=one(names,Q.paw(c))
        else: w=W[m]*lg; r[m]=w/w.sum(1,keepdims=True)
    return r
def strike(t,hi=.9):   # взмыл, сложил крылья, упал на врага когтями вперёд, отлетел назад
    k=lambda *v: key(t,(0,.28,.44,.52,.66,1),v); L,m,f=Q.hover(0); g=lambda n: A(*(*np.atleast_1d(L[n]),0,0)[:3]); a=lambda n,*v: tuple(g(n)+A(k(0,*v,0),0,0))
    z=k(UP,UP+hi,1.5,1.25,1.7,UP); y=k(0,.7,-1.7,-2.0,-1.5,0); r=A(1,1,1)
    P=dict(Hips=a('Hips',-10,6,-6,-4),Spine=a('Spine',-4,-2,2,0),Chest=a('Chest',-6,4,8,4),Neck=a('Neck',4,2,12,6),Head=a('Head',10,4,-10,-6),Tail1=a('Tail1',-12,26,20,8),Tail2=a('Tail2',-8,18,10,6),Tail3=a('Tail3',-6,12,4,4))
    e=st(.12,0,t)+st(.88,1,t); W=Q.wings(k(-22,-34,-14,46,72,-22),k(4,-10,34,-4,-8,4),k(4,-14,34,-10,-12,4),k(0,0,30,0,-4,0)); P.update({n:tuple(A(*W[n])*(1-e)+A(*L[n])*e) for n in W})
    F=lambda v,s: (v[0]+k(0,-.2,-1.5,-1.7,-.9,0)*s+y,v[1]-UP+z+k(0,.2,.15,-.5,-.2,0),v[2]+k(0,0,-75,-60,-20,0),v[3]+k(0,-10,-95,-20,10,0)); B=lambda v,s: (v[0]+k(0,.1,-.7,-1.0,-.4,0)*s+y,v[1]-UP+z+k(0,.1,.3,.35,.2,0),v[2]+k(0,0,-20,-25,-10,0),v[3]+k(0,0,-35,-20,0,0))
    return Q.solve(P,A(0,y,z),{'FL':F(f['FL'],1),'FR':F(f['FR'],.85),'BL':B(f['BL'],1),'BR':B(f['BR'],.8)})
def beside(t,W,P,dy,dz,lg):   # стойка в воздухе плюс добавки; W: крылья, P: повороты, lg: насколько подобраны лапы
    L,m,f=Q.hover(0,2); e=st(.14,0,t)+st(.86,1,t); g=lambda n: A(*(*np.atleast_1d(L[n]),0,0)[:3])
    for n,d in P.items(): L[n]=tuple(g(n)+A(*(*np.atleast_1d(d),0,0)[:3]))
    L.update({n:tuple(A(*W[n])*(1-e)+g(n)*e) for n in W}); return Q.solve(L,m+A(0,dy,dz),{n:(v[0]+dy,v[1]+dz+.25*lg,v[2]+22*lg,v[3]+30*lg) for n,v in f.items()})
def wind(t):   # занёс крылья и дважды хлестнул ветром
    k=lambda *v: key(t,(0,.22,.4,.54,.7,1),v); a=k(-22,-46,54,-34,60,-22)
    return beside(t,Q.wings(a,k(4,-12,-14,-10,-16,4),k(4,-20,-18,-18,-20,4),k(0,24,-30,20,-34,0)),dict(Hips=k(0,-12,8,-8,8,0),Chest=k(0,-8,6,-4,8,0),Neck=k(0,-10,8,-4,10,0),Head=k(0,8,-10,0,-12,0),Tail1=k(0,-10,14,-4,16,0),Tail2=k(0,-8,10,0,12,0)),k(0,.6,-.3,.1,-.4,0),k(0,.3,.1,.35,.05,0),k(0,0,.6,.2,.6,0))
def cry(t):   # раскинул крылья и закричал в небо
    k=lambda *v: key(t,(0,.3,.72,1),v); w=S_(t*8)*st(.25,.35,t)*st(.85,.7,t)
    return beside(t,Q.wings(k(-22,-30,-28,-22)+3*w,k(4,-10,-10,4),k(4,-16,-16,4)+3*w,k(0,12,12,0)),dict(Hips=k(0,-8,-8,0),Chest=k(0,-10,-10,0),Neck=(k(0,-20,-22,0),2*w,0),Head=(k(0,-26,-28,0),3*w,3*w),Tail1=k(0,-14,-14,0),Tail2=(k(0,-8,-8,0),0,6*w)),0,k(0,.5,.55,0),k(0,.5,.5,0))
ANIMS=dict(Idle=(3.0,Q.idle),Walk=(1.0,Q.walk),Run=(1.7,Q.run),Attack=(1.3,strike),Hit=(.6,Q.hit),Faint=(1.6,Q.faint),Cast=(1.2,wind),Buff=(1.2,cry),Ultimate=(1.7,lambda t: strike(t,3.))); SPEED={'Walk':5.,'Run':16.}; CAM=(5.0,35)
