# fx_meshes.py папка_src/shared: детали эффектов способностей -> Props/Fx*.luau. Картинок нет: пластины с цветом в точках и светящиеся швы между ними.
# Пластины белые, цвет стихии ставит Effects.luau. Вперёд -Z, вверх +Y, место хвата в нуле.
import sys,base64,numpy as np; from math import pi,cos,sin,radians
from scipy.spatial import HalfspaceIntersection
A=np.array; rd=np.random.default_rng(7); unit=lambda v: A(v,float)/np.linalg.norm(v)
class Mesh:      # треугольники россыпью, у каждого свой оттенок
    def __init__(s): s.t=[]; s.c=[]
    def tri(s,a,b,c,shade=1.): s.t.append((a,b,c)); s.c.append(shade)
    def poly(s,p,shade=1.): [s.tri(p[0],p[i],p[i+1],shade) for i in range(1,len(p)-1)]
    def both(s,p,shade=1.): s.poly(p,shade); s.poly(p[::-1],shade)
def faces(planes,inside):   # выпуклое тело из плоскостей: список граней (нормаль, точки по кругу)
    H=A([[*n,-d] for n,d in planes]); V=HalfspaceIntersection(H,A(inside,float)).intersections; out=[]
    for n,d in planes:
        q=V[np.abs(V@n-d)<1e-6]; q=q[np.unique(q.round(5),axis=0,return_index=True)[1]]
        if len(q)<3: continue
        c=q.mean(0); u=unit(q[0]-c); w=np.cross(n,u); out.append((n,q[np.argsort(np.arctan2((q-c)@w,(q-c)@u))]))
    return out
def plates(planes,inside,gap,thick,body,glow,skip=0.):     # каждая грань: приподнятая пластина, в щелях светится сердцевина
    for n,q in faces(planes,inside):
        glow.poly(q); c=q.mean(0); far=np.linalg.norm(q-c,axis=1).max()
        if rd.random()<skip or far<gap*1.6: continue
        g=q+(c-q)*np.minimum(.75,gap/np.linalg.norm(q-c,axis=1))[:,None]; up=thick*rd.uniform(.6,1.5); tilt=rd.normal(size=3)*thick*.25; o=c+(g-c)*.93+n*up+[((p-c)@tilt)*n for p in g]
        s=rd.uniform(.78,1.08)*(.92+.12*n[1]); body.poly(o,s)
        for i in range(len(g)): j=(i+1)%len(g); body.poly(A([g[i],g[j],o[j],o[i]]),s*.72)
def turn(v,x=0,y=0,z=0):
    x,y,z=map(radians,(x,y,z)); X=A([[1,0,0],[0,cos(x),-sin(x)],[0,sin(x),cos(x)]]); Y=A([[cos(y),0,sin(y)],[0,1,0],[-sin(y),0,cos(y)]]); Zm=A([[cos(z),-sin(z),0],[sin(z),cos(z),0],[0,0,1]]); return A(v)@(Y@X@Zm).T
def spike(h,w,lean,at,sides=6,sharp=.62):   # гранёный кристалл: призма и косая вершина
    P=[]; k=rd.uniform(0,2*pi)
    for i in range(sides): a=k+2*pi*i/sides+rd.uniform(-.25,.25); n=unit((cos(a),rd.uniform(.02,.1),sin(a))); P.append((n,w*rd.uniform(.82,1.1)))
    for i in range(4): a=k+2*pi*i/4+rd.uniform(-.3,.3); n=unit((cos(a),w*rd.uniform(1.5,2.6)/h/(1-sharp)*.55,sin(a))); P.append((n,n@A([0,h*rd.uniform(.94,1.),0])))
    P.append((A([0,-1.,0]),h*.06)); R=lambda v: turn(v,*lean)
    return [(R(n),d+R(n)@A(at,float)) for n,d in P],R([0,h*.3,0])+at
def rock():
    b,g=Mesh(),Mesh(); P=[]; k=13
    for i in range(k): y=1-2*(i+.5)/k; a=i*2.39996+rd.uniform(-.2,.2); n=unit(A([(1-y*y)**.5*cos(a),y,(1-y*y)**.5*sin(a)])+rd.normal(size=3)*.12); P.append((n,rd.uniform(.82,1.05)))
    plates(P,(0,0,0),.1,.09,b,g,.08); return b,g
def spire():
    b,g=Mesh(),Mesh()
    for h,w,l,a in ((5.,.62,(3,0,4),(0,0,0)),(2.6,.42,(8,20,-24),(.5,0,.15)),(2.,.36,(-22,0,14),(-.35,0,-.35)),(1.3,.3,(26,0,20),(-.3,0,.45))): P,c=spike(h,w,l,a); plates(P,c,.075,.06,b,g)
    return b,g
def plate():      # щит: шестиугольная пластина лицом к -Z
    b,g=Mesh(),Mesh(); P=[(unit((cos(a),sin(a),0)),.9*(1.12 if i%3==0 else 1)) for i,a in enumerate(np.arange(6)*pi/3+pi/6)]
    P+=[(unit((cos(a)*.42,sin(a)*.42,-1)),.2) for a in np.arange(6)*pi/3+pi/6]+[(A([0,0,-1.]),.16),(A([0,0,1.]),.05)]; plates(P,(0,0,0),.07,.05,b,g); return b,g
def blade():      # след когтя: серп в плоскости XY, оба конца сходят в иглу
    g=Mesh(); n=18; a=np.linspace(radians(-72),radians(72),n); k=np.sin(np.linspace(0,pi,n))**.8*np.linspace(.75,1.1,n); R=3.; mid=np.c_[np.cos(a)*R,np.sin(a)*R,0*a]-[R*.72,0,0]; out=np.c_[np.cos(a),np.sin(a),0*a]
    r=A([mid+out*(k*.3)[:,None],mid+A([0,0,.16])*k[:,None],mid-out*(k*.22)[:,None],mid-A([0,0,.16])*k[:,None]])
    for i in range(n-1):
        for j in range(4): q=(j+1)%4; g.poly(A([r[j,i],r[j,i+1],r[q,i+1],r[q,i]])[::-1])
    return None,g
def flat(g,p): g.both(A(p,float))
def ring():       # ударная волна: тонкий рваный гребень, наружу торчат языки разной длины
    g=Mesh(); n=72; R=5.; a=np.arange(n)*2*pi/n; o=R*np.where(np.arange(n)%2,.93+.07*rd.random(n)*(np.arange(n)%3>0),.87); i_=R*(.85-.03*rd.random(n)); P=lambda r,k,y: A([cos(a[k%n])*r[k%n],y,sin(a[k%n])*r[k%n]]); m=i_*.5+R*.87*.5
    for k in range(n): g.poly(A([P(i_,k,0),P(m,k,.3),P(m,k+1,.3),P(i_,k+1,0)])[::-1]); g.poly(A([P(m,k,.3),P(o,k,0),P(o,k+1,0),P(m,k+1,.3)])[::-1])
    return None,g
def ray():        # луч вдоль -Z длиной 10: из точки разбухает, к концу сужается, грани с изломами
    g=Mesh(); z=A([0,.35,1.1,2.4,4.1,5.9,7.6,9.,10.]); w=A([.02,.7,1.,.8,.86,.68,.72,.5,.02]); m=8; q=[[A([cos(a)*k,sin(a)*k,-d]) for a in (np.arange(m)+.5*(i%2))*2*pi/m for k in [r*rd.uniform(.82,1.12)]] for i,(d,r) in enumerate(zip(z,w))]
    for i in range(len(z)-1):
        for j in range(m): n=(j+1)%m; g.poly(A([q[i][j],q[i][n],q[i+1][n],q[i+1][j]])[::-1])
    return None,g
def seal():       # рунный круг на земле: два обода, звезда из двух квадратов, руны между ободами
    g=Mesh(); R=5.; n=48
    def band(r,w,m=n,k0=0): [flat(g,[[cos(a)*r,0,sin(a)*r],[cos(b)*r,0,sin(b)*r],[cos(b)*(r-w),0,sin(b)*(r-w)],[cos(a)*(r-w),0,sin(a)*(r-w)]]) for a,b in ((k0+2*pi*i/m,k0+2*pi*(i+1)/m) for i in range(m))]
    def line(p,q,w): d=unit(A(q)-p); s=A([-d[1],d[0]])*w/2; flat(g,[[*(x),0][:1]+[0]+[x[1]] for x in (A(p)-s,A(q)-s,A(q)+s,A(p)+s)])
    band(R,.16); band(R*.76,.1); band(R*.3,.12,24)
    for k in (0,pi/4):
        q=[(cos(k+i*pi/2)*R*.75,sin(k+i*pi/2)*R*.75) for i in range(4)]; [line(q[i],q[(i+1)%4],.11) for i in range(4)]
    RUN=[[(0,-1,0,1),(0,1,.6,.4),(0,.2,.6,-.4)],[(-.5,-1,-.5,1),(.5,-1,.5,1),(-.5,.4,.5,-.3)],[(0,-1,0,1),(0,1,.6,.4),(0,1,-.6,.4)],[(0,-.4,.5,.3),(.5,.3,0,1),(0,1,-.5,.3),(-.5,.3,0,-.4),(0,-.4,0,-1)],[(-.5,-1,-.5,1),(-.5,1,.5,.3),(.5,.3,-.5,-.2),(-.5,-.2,.5,-1)],[(-.5,1,0,.1),(.5,1,0,.1),(0,.1,0,-1)]]
    for i in range(12):
        a=2*pi*(i+.5)/12; f=lambda x,y: (cos(a)*(R*.875+y*.4)-sin(a)*x*.42,sin(a)*(R*.875+y*.4)+cos(a)*x*.42)
        for x0,y0,x1,y1 in RUN[i%6]: line(f(x0,y0),f(x1,y1),.11)
    return None,g
def crack():      # трещины по земле: ломаные ветви, к концам сходят на нет
    g=Mesh()
    for i in range(9):
        a=2*pi*i/9+rd.uniform(-.25,.25); L=rd.uniform(3.,5.); p=A([0.,0.]); w=.5; k=6; pts=[p]; ws=[.42]
        for s in range(k): a+=rd.uniform(-.55,.55); p=p+A([cos(a),sin(a)])*L/k; pts.append(p); ws.append(.4*(1-(s+1)/k)**.8*rd.uniform(.7,1.2))
        def strip(pts,ws):
            for s in range(len(pts)-1):
                d=unit(pts[s+1]-pts[s]); q=A([-d[1],d[0]]); c=[pts[s]-q*ws[s]/2,pts[s+1]-q*ws[s+1]/2,pts[s+1]+q*ws[s+1]/2,pts[s]+q*ws[s]/2]; c=[[x[0],0,x[1]] for x in c]; flat(g,c if ws[s+1]>.01 else [c[0],c[1],c[3]])
        strip(pts,ws); s=rd.integers(2,4); b=a+rd.choice([-1,1])*1.; strip([pts[s],pts[s]+A([cos(b),sin(b)])*.6,pts[s]+A([cos(b+.4),sin(b+.4)])*1.3],[ws[s]*.7,ws[s]*.45,0])
    return None,g
def swirl():      # виток вихря: лента по спирали вверх, снизу узко, оба конца острые
    g=Mesh(); n=56; t=np.linspace(0,1,n); a=t*2*pi*1.9; r=1.1+2.*t**1.2; y=t*6; w=np.sin(pi*t)**.7*(.25+.4*t); c=np.c_[np.cos(a)*r,y,np.sin(a)*r]; o=np.c_[np.cos(a),0*a,np.sin(a)]
    lo,hi=c-A([0,1,0])*(w/2)[:,None],c+A([0,1,0])*(w/2)[:,None]+o*(w*.35)[:,None]
    for i in range(n-1): flat(g,[lo[i],lo[i+1],hi[i+1],hi[i]])
    return None,g
def star():       # искра: вытянутый восьмигранник с узкой талией
    g=Mesh(); p=[(0,1.6,0),(0,-1.6,0)]; m=[(.42,0,0),(.14,0,.14),(0,0,.42),(-.14,0,.14),(-.42,0,0),(-.14,0,-.14),(0,0,-.42),(.14,0,-.14)]
    for i in range(8): a,b=m[i],m[(i+1)%8]; g.tri(A(p[0]),A(b),A(a)); g.tri(A(p[1]),A(a),A(b))
    return None,g
def bolt():       # молния вдоль -Z от нуля, длина 10, с ответвлениями
    g=Mesh()
    def run(p,q,w0,w1,k,wob):
        t=np.linspace(0,1,k+1); c=p+(q-p)*t[:,None]; c[1:-1]+=rd.uniform(-1,1,(k-1,3))*[wob,wob,.15]; w=w0+(w1-w0)*t; a0=rd.uniform(0,2)
        r=A([[c[i]+A([cos(a),sin(a),0])*w[i] for a in a0+np.arange(4)*pi/2] for i in range(k+1)])
        for i in range(k):
            for j in range(4): z=(j+1)%4; g.poly(A([r[i,j],r[i,z],r[i+1,z],r[i+1,j]])[::-1])
        return c
    c=run(A([0,0,0.]),A([0,0,-10.]),.2,.12,9,.62)
    for i,s in ((2,1),(4,-1),(6,1)): run(c[i],c[i]+A([s*rd.uniform(1,1.8),rd.uniform(-1.2,1.2),-1.8]),.1,.0,3,.25)
    return None,g
# ---- сцены особых ударов: свои цвета в точках (r,g,b), раскалённое от жёлтого до тёмно-красного ----
HOT=A([[1.05,.93,.55],[1.05,.62,.14],[1.,.3,.03],[.55,.07,.01],[.2,.02,.01]])
def hot(k): k=float(np.clip(k,0,1))*4; i=min(3,int(k)); return HOT[i]+(HOT[i+1]-HOT[i])*(k-i)
def slab():       # кусок каменного пола: ровный верх, рваный низ, по излому светится жила
    b,g=Mesh(),Mesh(); k=7; P=[(A([0,1.,0]),.3)]
    for i in range(k): a=2*pi*(i+rd.uniform(-.28,.28))/k; P.append((unit((cos(a),rd.uniform(-.12,.12),sin(a))),rd.uniform(.95,1.5)))
    for i in range(6): a=2*pi*(i+rd.uniform(-.3,.3))/6; P.append((unit((cos(a)*rd.uniform(.5,1.1),-1,sin(a)*rd.uniform(.5,1.1))),rd.uniform(.42,.66)))
    plates(P,(0,0,0),.05,.06,b,g); return b,g
def tile(b,p,up,shade):     # плита по контуру p толщиной up вниз
    p=A(p,float); q=p-[0,up,0]; c=p.mean(0); q=c-[0,up,0]+(q-c+[0,up,0])*.8; n=np.cross(p[1]-p[0],p[2]-p[0]); p,q=(p,q) if n[1]>0 else (p[::-1],q[::-1]); b.poly(p,shade); b.poly(q[::-1],shade*.5)
    for i in range(len(p)): j=(i+1)%len(p); b.poly(A([p[i],q[i],q[j],p[j]]),shade*.68)
def rift():       # разлом вдоль -Z длиной 10: лава в глубине и вздыбленные по краям плиты
    b,g=Mesh(),Mesh(); n=13; z=np.linspace(0,10,n); x=np.cumsum(np.r_[0,rd.choice([-1,1],n-1)*rd.uniform(.12,.5,n-1)]); x-=np.linspace(x[0],x[-1],n); w=np.interp(z,[0,1.,3.5,7,9,10],[.12,.55,.85,.7,.35,.0])*rd.uniform(.8,1.2,n)
    for k,y,h in ((1.,.03,.55),(.55,.06,.18)):
        for i in range(n-1): c=[[x[i]-w[i]*k,y,-z[i]],[x[i+1]-w[i+1]*k,y,-z[i+1]],[x[i+1]+w[i+1]*k,y,-z[i+1]],[x[i]+w[i]*k,y,-z[i]]]; g.both(c,hot(h+rd.uniform(-.06,.06)+.25*abs(i-5)/6))
    for i in (2,4,6,8,10):    # боковые трещины сходят на нет
        s=rd.choice([-1,1]); p=A([x[i]+s*w[i]*.8,-z[i]]); a=rd.uniform(-.2,.9); q=[.3,.2,.12,0]; L=rd.uniform(.8,1.5)
        for j in range(3): d=A([s*cos(a),-sin(a)]); m=p+d*L/2; e=A([-d[1],d[0]]); c=[p-e*q[j]/2,m-e*q[j+1]/2,m+e*q[j+1]/2,p+e*q[j]/2]; g.both([[v[0],.04,v[1]] for v in c],hot(.45+j*.18)); p=m; a+=rd.uniform(-.7,.7)
    for s in (-1,1):
        i=0
        while i<n-1:          # плиты по кромке: внутренний край задран
            j=min(n-1,i+rd.integers(1,3)); d=rd.uniform(.7,1.5); h=rd.uniform(.06,.32); e=.12; m0,m1=-z[i]-e*(j-i),-z[j]+e*(j-i)
            tile(b,[[x[i]+s*(w[i]+.02),h*rd.uniform(.5,1),m0],[x[j]+s*(w[j]+.02),h,m1],[x[j]+s*(w[j]+d*rd.uniform(.7,1)),.02,m1+.1],[x[i]+s*(w[i]+d),.02,m0-.1]],.22,rd.uniform(.72,1.05)); i=j
    return b,g
def crater():     # воронка: озеро лавы с коркой, вокруг стоят дыбом плиты пола
    b,g=Mesh(),Mesh(); n=28; a=np.arange(n)*2*pi/n; R=[0,1.3,2.6,3.9,5.6]; H=[.02,.12,.34,.5,.8]; r=[[A([cos(q)*k*rd.uniform(.92,1.08),.05,sin(q)*k*rd.uniform(.92,1.08)]) for q in a] for k in R]
    for i in range(4):
        for k in range(n): j=(k+1)%n; c=[r[i][k],r[i+1][k],r[i+1][j],r[i][j]]; g.poly(A(c)[::-1],A([hot(H[i]),hot(H[i+1]),hot(H[i+1])])); g.tri(c[0],c[3],c[2],A([hot(H[i]),hot(H[i]),hot(H[i+1])]))
    for i in range(16):       # корка на лаве
        q=i*2.39996; k=1.1+2.9*((i+.5)/16)**.5; c=A([cos(q)*k,0,sin(q)*k]); m=rd.integers(4,7); e=rd.uniform(.35,.72); t=rd.uniform(0,6); tile(b,[c+[cos(t+2*pi*v/m)*e*rd.uniform(.75,1.2),.12+rd.uniform(0,.08),sin(t+2*pi*v/m)*e*rd.uniform(.75,1.2)] for v in range(m)],.1,rd.uniform(.5,.75))
    for k0,k1,h,cnt,o in ((3.9,5.7,(1.,2.1),12,0),(5.2,7.1,(.35,1.),14,.3)):      # лепестками: внутренний край внизу, внешний торчит
        for i in range(cnt):
            q=2*pi*(i+o+rd.uniform(-.16,.16))/cnt; f=pi/cnt*.92; u=rd.uniform(*h); p=lambda k,d,y: [cos(q+d)*k,y,sin(q+d)*k]; s=rd.uniform(.72,1.08); e=rd.uniform(-.35,.35)
            tile(b,[p(k0,-f*.9,-.05),p(k0,f*.9,-.05),p(k1*rd.uniform(.94,1.04),f*rd.uniform(.6,1.),u+e*.5),p(k1*1.05,f*rd.uniform(-.2,.2),u*1.12),p(k1*rd.uniform(.94,1.04),-f*rd.uniform(.6,1.),u-e*.5)],.34,s)
    return b,g
def flame():      # язык лавы: пучок гнутых гранёных языков, у земли жёлтый, к остриям тёмно-красный. Рост 5
    g=Mesh(); T=A([0,.14,.32,.52,.7,.87,1.]); W=A([.62,1.,.95,.7,.45,.2,0.]); m=5
    for i in range(9):
        q=i*2.39996+.4; r0=0 if i==0 else .3+.6*(i/8)**.6; h=5. if i==0 else rd.uniform(1.7,3.9)*(1.1-.4*i/8); w=.72 if i==0 else rd.uniform(.34,.56); out=.35 if i==0 else rd.uniform(.3,1.); sw=rd.uniform(.35,.6)*h/5*rd.choice([-1,1]); ph=rd.uniform(0,1.5); rows=[]
        for t,k in zip(T,W*w): d=sw*(np.sin(4.2*t+ph)-np.sin(ph)); c=A([cos(q)*(r0+out*t**1.7)-sin(q)*d,h*t,sin(q)*(r0+out*t**1.7)+cos(q)*d]); rows.append([c+A([cos(v),0,sin(v)])*k*(1.25 if x==0 else .85) for x,v in enumerate(q+np.arange(m)*2*pi/m+t*1.1)])
        for a in range(6):
            for v in range(m):
                j=(v+1)%m; e=rd.uniform(-.07,.07)+(.1 if v in(2,3) else -.04); c0,c1=[hot(.03+(.5+.32*(i>0))*T[a+x]*(.75+h/20)+e) for x in (0,1)]; g.tri(rows[a][v],rows[a+1][v],rows[a+1][j],A([c0,c1,c1])); g.tri(rows[a][v],rows[a+1][j],rows[a][j],A([c0,c1,c0]))
    for i in range(6):        # оторвавшиеся капли над языками
        q=i*2.39996; c=A([cos(q)*rd.uniform(.3,1.5),rd.uniform(2.6,5.2),sin(q)*rd.uniform(.3,1.5)]); z=rd.uniform(.09,.2); M_=[A([cos(v)*z,0,sin(v)*z]) for v in np.arange(4)*pi/2+q]; u,l=A([0,z*2.6,0]),A([0,-z*1.5,0]); [(g.tri(c+u,c+M_[(v+1)%4],c+M_[v],hot(.5+.1*v)),g.tri(c+l,c+M_[v],c+M_[(v+1)%4],hot(.35))) for v in range(4)]
    return None,g
def sky():        # небо изнутри: сфера радиусом 10 из тёмных плит с фаской, щели разной ширины, на полюсе +Y пролом
    from scipy.spatial import SphericalVoronoi
    b,g=Mesh(),Mesh(); n=330; k=(np.arange(n)+.5)/n; an=pi*k**.6; q=np.arange(n)*2.39996; sp=.55*np.sqrt(4*pi/n)*np.interp(an,[0,1,3],[.6,1,1.2]); an=np.clip(an+rd.uniform(-1,1,n)*sp,.02,pi-.02); q=q+rd.uniform(-1,1,n)*sp/np.maximum(np.sin(an),.15); P=np.c_[np.sin(an)*np.cos(q),np.cos(an),np.sin(an)*np.sin(q)]
    V=SphericalVoronoi(P,1.); V.sort_vertices_of_regions(); away=lambda v: np.arccos(np.clip(unit(v)[1],-1,1))
    def shrink(p,gap):     # каждый край отступает внутрь на своё расстояние
        N=[A([d[1],-d[0]]) for d in (unit(p[(i+1)%len(p)]-p[i]) for i in range(len(p)))]; c=p.mean(0); H=[]
        for e,m in zip(p,N): m=m if m@(e-c)>0 else -m; H.append([*m,-(m@e)+gap[len(H)]])
        H=A(H); d=-(H[:,:2]@c+H[:,2])
        if d.min()<.004: return None
        v=HalfspaceIntersection(H,c).intersections; v=v[np.unique(v.round(6),axis=0,return_index=True)[1]]; o=v-v.mean(0); return v[np.argsort(np.arctan2(o[:,1],o[:,0]))]
    for i,R in enumerate(V.regions):
        c=P[i]; f=away(c)
        if f<.2: continue                       # здесь пролом
        ux=unit(np.cross(c,[0,0,1.]) if abs(c[2])<.9 else np.cross(c,[1.,0,0])); uy=np.cross(c,ux); p=V.vertices[R]; p=np.c_[p@ux,p@uy]; e=np.r_[True,np.linalg.norm(np.diff(p,axis=0),axis=1)>1e-6]; p=p[e]; far=np.linalg.norm(p-p.mean(0),axis=1).mean()
        gap=np.interp(f,[.2,.4,.9,1.8,3.2],[.02,.011,.006,.004,.004])*np.exp(rd.normal(0,.75,len(p))); a=shrink(p,gap)
        if a is None or len(a)<3: continue
        bv=far*rd.uniform(.12,.24); z=shrink(a,np.full(len(a),bv))
        if z is None: continue
        ang=lambda v,o: np.arctan2(v[:,1]-o[1],v[:,0]-o[0]); o=a.mean(0); up=lambda v,r: unit(c+ux*v[0]+uy*v[1])*r; tl=rd.normal(size=2)*.12; lift=rd.uniform(-.012,.02)
        tone=rd.uniform(.55,1.25); base=A([.105,.08,.088])*tone*np.interp(f,[.2,1.2,3],[1.15,.8,.6]); near=lambda v: A([.95,.3,.05])*np.interp(away(v),[.2,.5,1.,1.8],[1.,.5,.2,.09])
        Z=[up(v,.985-lift+(v-o)@tl) for v in z]; O=[up(v,1.) for v in a]; side=np.interp(np.dot(unit(c),[0,1,0]),[-1,1],[0,.05])
        def face(t,cl):
            m=np.cross(t[1]-t[0],t[2]-t[0]); t,cl=(t,cl) if m@c<0 else (t[::-1],cl[::-1]); b.tri(t[0]*10,t[1]*10,t[2]*10,A(cl))
        for j in range(1,len(Z)-1): face([Z[0],Z[j],Z[j+1]],[base+near(Z[x])*.13 for x in (0,j,j+1)])
        # фаска: сшиваем внутренний и внешний контур по углу
        ia,iz=list(np.argsort(ang(a,o))),list(np.argsort(ang(z,o))); ea=sorted([(ang(a,o)[x],0,x) for x in ia]+[(ang(z,o)[x],1,x) for x in iz]); la,lz=ia[-1],iz[-1]
        for t_,w,x in ea:
            sh=rd.uniform(.75,1.2); ca=lambda v: (base*1.5+near(O[v])*.9)*sh; cz=lambda v: (base*1.25+near(Z[v])*.22)*sh
            if w==0: face([O[la],O[x],Z[lz]],[ca(la),ca(x),cz(lz)]); la=x
            else: face([O[la],Z[x],Z[lz]],[ca(la),cz(x),cz(lz)]); lz=x
    n=36; m=18; pt=lambda i,j: A([sin(pi*i/m)*cos(2*pi*j/n),cos(pi*i/m),sin(pi*i/m)*sin(2*pi*j/n)])*10.3; k=lambda i: hot(np.interp(pi*i/m,[0,.16,.36,.8,1.5,3.2],[-.1,.04,.3,.58,.72,.86]))
    for i in range(m):
        for j in range(n): a_,b_,c_,d_=pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1); g.tri(a_,b_,c_,A([k(i),k(i+1),k(i+1)])); g.tri(a_,c_,d_,A([k(i),k(i+1),k(i)]))
    return b,g
lua=lambda x: '{ '+', '.join(f'{v:.3f}' for v in x)+' }'
def info(name,m,glow):
    V=A(m.t,float).reshape(-1,3); C=np.concatenate([np.broadcast_to(A(c,float),(3,3)) for c in m.c]); C=(np.clip(C,0,1.1)/1.1*255).round(); K,ix=np.unique(np.c_[V.round(4),C],axis=0,return_inverse=True); ix=ix.ravel(); V,C=K[:,:3],K[:,3:].astype('u1'); lo,hi=V.min(0),V.max(0); c=(lo+hi)/2; n=len(V); assert n<65535 and np.abs(V-c).max()<16.3
    ids=np.zeros((n,4),'u1'); w=ids.copy(); w[:,0]=255; raw=((V-c)*2000).round().astype('<i2').tobytes()+C.tobytes()+ids.tobytes()+w.tobytes()+ix.astype('<u2').tobytes(); raw+=b'\0'*(-len(raw)%3)
    return f'{{ name = "{name}", glow = {str(glow).lower()}, color = "FFFFFF", center = {lua(c)}, size = {lua(np.maximum(hi-lo,.02))}, verts = {n}, tris = {len(m.t)}, flat = 0, data = "{base64.b64encode(raw).decode()}" }}',len(m.t),(hi-lo),(lo,hi)
ALL=dict(Rock=rock,Spire=spire,Plate=plate,Blade=blade,Ring=ring,Seal=seal,Crack=crack,Swirl=swirl,Star=star,Bolt=bolt,Ray=ray,Slab=slab,Rift=rift,Crater=crater,Flame=flame,Sky=sky)
def write(root,all,made='fx_meshes.py'):
    for name,f in all.items():
        b,g=f(); M=[info('Body',b,False)] if b else []; M.append(info('Glow',g,True)); lo=np.min([m[3][0] for m in M],0); hi=np.max([m[3][1] for m in M],0); c=(lo+hi)/2; s=hi-lo
        t='\n'.join([f'-- Собрано models/src/fx/{made}, руками не менять.','return {',f'\theight = {hi[1]:.2f},','\tbones = { { "Root", 0, 0, 0, 0 } },','\tmoving = {},','\tmeshes = {',*[f'\t\t{m[0]},' for m in M],'\t},',f'\tshapes = {{ {{ 0, true, true, "FFFFFF", {c[0]:.3f}, {c[1]:.3f}, {c[2]:.3f}, 0, 0, 0, 1, {max(s[0],.05):.3f}, {max(s[1],.05):.3f}, {max(s[2],.05):.3f} }} }},','}','']); open(f'{root}/Props/Fx{name}.luau','w').write(t); print('Fx'+name,'треуг.',[m[1] for m in M],'размер',s.round(2),'КБ',len(t)//1000)
if __name__=='__main__': write(sys.argv[1],ALL)
