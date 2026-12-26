# scene_meshes.py папка_src/shared [имена...]: крупные детали для сцен особых ударов (Scenes) -> Props/Fx*.luau. Цвета сразу в точках: белый цвет части их не меняет.
# Небеса смотрят внутрь, радиус 10. У остальных ноль на земле, вверх +Y, вперёд -Z.
import sys; import fx_meshes as F; from fx_meshes import *
from scipy.spatial import ConvexHull; from scipy.interpolate import CubicSpline
def ramp(*c): c=A(c); return lambda k: (lambda k,i: c[i]+(c[i+1]-c[i])*(k-i))(*(lambda k: (k,min(len(c)-2,int(k))))(float(np.clip(k,0,1))*(len(c)-1)))
ICE=ramp([1.05,1.1,1.1],[.6,.95,1.05],[.16,.62,.95],[.04,.25,.6],[.01,.07,.22]); SEA=ramp([.95,1.1,1.08],[.45,.98,1.],[.07,.6,.78],[.02,.31,.52],[.01,.12,.28]); WIND=ramp([1.05,1.1,1.05],[.65,1.,.95],[.25,.75,.72],[.09,.32,.36],[.03,.1,.14]); MOSS=ramp([1.05,1.1,.75],[.75,1.05,.3],[.3,.8,.15],[.07,.35,.08],[.02,.1,.03])
GOLD=ramp([1.1,1.08,.9],[1.05,.88,.42],[1.,.6,.12],[.55,.26,.04],[.2,.07,.02]); VOID=ramp([1.05,.9,1.1],[.85,.5,1.1],[.5,.16,.95],[.2,.05,.45],[.05,.01,.12]); GREY=ramp([1.1]*3,[.95]*3,[.6]*3,[.32]*3,[.14]*3)
def noise(seed,scale,k=7): r=np.random.default_rng(seed); D=r.normal(size=(k,3))*scale; f=r.uniform(0,6.3,k); return lambda p: np.sin(np.asarray(p)@D.T+f).sum(-1)/k*1.6
sm=lambda x,a,b: (lambda t: t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def dome(P,col,disp=None,jit=.09,flat=.55):    # небо из гранёных треугольников. col(направления) -> цвета, disp: насколько ближе или дальше
    P=P/np.linalg.norm(P,axis=1)[:,None]; H=ConvexHull(P).simplices; V=P*10*(1 if disp is None else disp(P)[:,None]); C=col(P); g=Mesh()
    for t in H:
        a,b,c=V[t]; t=t if np.cross(b-a,c-a)@(a+b+c)<0 else t[::-1]; k=C[t]; k=(k*(1-flat)+k.mean(0)*flat)*(1+rd.uniform(-jit,jit)); g.tri(*V[t],k)
    return g
def dots(n,top,low=60):    # точки: n густо от полюса до угла top, снизу редко
    k=(np.arange(n)+.5)/n; y=1-k*(1-cos(top)); q=np.arange(n)*2.39996; P=np.c_[np.sqrt(1-y*y)*np.cos(q),y,np.sqrt(1-y*y)*np.sin(q)]; k=(np.arange(low)+.5)/low; q=np.arange(low)*2.39996; y=cos(top)-.03-k*(cos(top)+.96); L=np.c_[np.sqrt(1-y*y)*np.cos(q),y,np.sqrt(1-y*y)*np.sin(q)]; return np.r_[P+rd.normal(size=P.shape)*.35/n**.5,L]
mix=lambda a,b,t: np.asarray(a)*(1-np.asarray(t)[...,None])+np.asarray(b)*np.asarray(t)[...,None]
aurora_sky=lambda P: (lambda el: mix(mix([.01,.028,.1],[.035,.15,.3],sm(el,.8,-.05)),[.005,.02,.05],sm(el,-.02,-.3)))(np.arcsin(np.clip(P[:,1],-1,1)))
def aurora():     # полярная ночь: тёмно-синее небо, перед ним складки сияния, сверху тают в небе
    g=dome(dots(700,1.75),aurora_sky); r=np.random.default_rng(21)
    for f0,wide,low,h,c1,c2,R in ((-1.6,1.5,.22,.62,[.12,1.05,.72],[.05,.42,.62],9.3),(-.9,1.2,.52,.6,[.25,.8,1.1],[.3,.16,.85],8.9),(1.5,1.6,.25,.6,[.15,1.05,.8],[.12,.3,.8],9.2),(2.6,1.1,.6,.55,[.3,.7,1.1],[.35,.12,.75],8.8),(.35,.9,.42,.5,[.12,.95,.75],[.08,.3,.7],9.)):
        n=int(wide*52); a=np.linspace(-wide,wide,n+1); w=np.sin(a*4+f0)*.05+np.sin(a*9)*.03; e=low+.12*np.sin(a*2.1+f0*2)+.05*np.sin(a*6.3); b=np.convolve(r.uniform(.25,1.15,n+3),[.25,.5,.25],'valid')*np.cos(a/wide*pi/2)**.6; tall=h*np.convolve(r.uniform(.5,1.2,n+3),[.25,.5,.25],'valid')
        K=[(-.045,0.),(.0,1.),(.22,.62),(.55,.26),(1.,0.)]; q=lambda i,k: (lambda f,l: A([cos(l)*sin(f),sin(l),-cos(l)*cos(f)]))(f0+a[i]+w[i]*(1+k),e[i]+K[k][0]*(tall[i] if k else 1))
        for i in range(n):
            for k in range(4):
                t=[q(i,k),q(i+1,k),q(i+1,k+1),q(i,k+1)]; sky=aurora_sky(A(t)); m=[(i,k),(i+1,k),(i+1,k+1),(i,k+1)]; C=[sky[x]+(A(c1)*(1-K[z][0] if z else 1)+A(c2)*(K[z][0] if z else 0))*K[z][1]*b[y] for x,(y,z) in enumerate(m)]; t=[x*R for x in t]
                for u in ((0,1,2),(0,2,3)): v=A([t[x] for x in u]); o=np.cross(v[1]-v[0],v[2]-v[0])@v[0]<0; u=u if o else u[::-1]; g.tri(*[t[x] for x in u],A([C[x] for x in u]))
    star(g,90,[.75,.95,1.1]); return None,g
def star(g,n,c,top=1.35):
    for _ in range(n):
        y=rd.uniform(cos(top),1); q=rd.uniform(0,2*pi); d=A([(1-y*y)**.5*cos(q),y,(1-y*y)**.5*sin(q)]); u=unit(np.cross(d,[.3,.2,.9])); v=np.cross(d,u); s=rd.uniform(.02,.06); o=d*9.3; k=A(c)*rd.uniform(.6,1.1)
        for a,b in ((u,v),(v,-u),(-u,-v),(-v,u)): g.both(A([o,o+a*s,o+(a+b)*s*.22,o+b*s]),k)
def vortex():     # грозовое небо закручено вокруг светлого глаза на полюсе
    n1=noise(3,2.6); n2=noise(4,8.)
    def arms(P): t=np.arccos(np.clip(P[:,1],-1,1)); f=np.arctan2(P[:,2],P[:,0]); return t,.5+.5*np.sin(f+11.5*np.log(t+.28)+1.1*n1(P))*(.75+.25*np.sin(5*f+3*np.log(t+.2)))
    def col(P):
        t,v=arms(P); v=np.clip(v**1.6+.22*n2(P)*v,0,1); C=mix([.02,.055,.075],[.3,.56,.6],v); near=np.exp(-np.clip(t-.2,0,9)*1.9); C=C*(.34+1.15*near)[:,None]+mix([0,0,0],[.12,.36,.36],near*v); C=mix(C,[.5,.95,1.05],sm(t,.27,.17)); return mix(C,[.02,.04,.055],sm(t,1.35,1.9))
    def disp(P): t,v=arms(P); return 1-.12*v*sm(t,.2,.5)+.06*sm(t,.25,.1)
    k=(np.arange(1500)+.5)/1500; an=pi*.62*k**.62; q=np.arange(1500)*2.39996; P=np.c_[np.sin(an)*np.cos(q),np.cos(an),np.sin(an)*np.sin(q)]; return None,dome(np.r_[P,dots(8,1.97,60)[8:]],col,disp,.1,.6)
def cave():       # своды под землёй: гранёные скалы, каменные сосульки, гроздья зелёных кристаллов
    n1,n2=noise(5,2.6),noise(6,6.5); g=Mesh(); L=unit([.45,-.55,.55]); disp=lambda P: 1-.24*np.abs(n1(P))-.13*np.abs(n2(P))
    shade=lambda n,d: (.2+1.15*max(0,n@L)+.45*max(0,n@unit([-.8,-.1,-.3])))*rd.uniform(.86,1.14)
    P=dots(1150,1.8); P/=np.linalg.norm(P,axis=1)[:,None]; H=ConvexHull(P).simplices; V=P*10*disp(P)[:,None]
    for t in H: a,b,c=V[t]; t=t if np.cross(b-a,c-a)@(a+b+c)<0 else t[::-1]; n=unit(np.cross(V[t[1]]-V[t[0]],V[t[2]]-V[t[0]])); g.tri(*V[t],A([.26,.205,.145])*shade(n,0))
    def cone(o,e,h,w,k,col):
        u=unit(np.cross(e,[.2,.3,.9])); v=np.cross(e,u); a0=rd.uniform(0,6); R=[[o+(u*cos(x)+v*sin(x))*w*z*rd.uniform(.8,1.15)+e*h*y for x in a0+np.arange(k)*2*pi/k] for y,z in ((-.12,1.25),(.3,.62),(.65,.3))]; tip=o+e*h
        for i in range(3):
            for j in range(k):
                z=(j+1)%k; q=[R[i][j],R[i][z],R[i+1][z],R[i+1][j]] if i<2 else [R[2][j],R[2][z],tip]; q=A(q); n=np.cross(q[1]-q[0],q[2]-q[0]); q,n=(q,n) if n@(q.mean(0)-o-e*h*.4)>0 else (q[::-1],-n); g.poly(q,col(unit(n),i))
    at=lambda y,q: A([(1-y*y)**.5*cos(q),y,(1-y*y)**.5*sin(q)])
    for i in range(46): d=at(rd.uniform(.3,.97),i*2.39996); r=float(disp(d[None])[0])*10; h=rd.uniform(1.2,3.4); cone(d*r,unit(-d*.45+[0,-1,0]),h,h*rd.uniform(.17,.26),6,lambda n,i: A([.27,.21,.15])*shade(n,0)*(1-.12*i))
    for i in range(34):
        d=at(rd.uniform(.03,.8),i*2.39996+1); r=float(disp(d[None])[0])*10
        for j in range(rd.integers(3,6)): e=unit(-d+rd.normal(size=3)*.42); h=rd.uniform(.5,1.7)*(1.25 if j==0 else .8); cone(d*r+rd.normal(size=3)*.22,e,h,h*.15,5,lambda n,i: MOSS(.5-.2*i+rd.uniform(-.08,.08))*(.65+.5*max(0,n@L)))
    return None,g
def heaven_sky(P):
    t=np.arccos(np.clip(P[:,1],-1,1)); C=A([GOLD(np.clip(x,0,1)) for x in .22+t*.55])*(np.exp(-t*1.35)*1.2+.05)[:,None]; return mix(C,[.13,.045,.05],sm(t,1.1,2.)*.85)
def rays(g,sky,n,ramp_,far,R,wide,power):     # клинья света от полюса, к концу тают в небе
    r=np.random.default_rng(22)
    for i in range(n):
        f=2*pi*(i+r.uniform(-.35,.35))/n; w=wide*r.uniform(.3,1.4); L=far*r.uniform(.45,1.); b=r.uniform(.4,1.)*power; T=[.1,.25,.45,.7,1.]; p=lambda t,x: A([sin(t)*cos(f+x),cos(t),sin(t)*sin(f+x)])
        for k in range(4):
            t0,t1=T[k]*L,T[k+1]*L; q=[p(t0,-w),p(t0,w),p(t1,w),p(t1,-w)]; S=sky(A(q)); m=[1-T[k],1-T[k],1-T[k+1],1-T[k+1]]; C=[S[x]+ramp_(.12+.5*(1-m[x]))*m[x]**1.7*b for x in range(4)]; q=[x*R for x in q]
            for u in ((0,1,2),(0,2,3)): v=A([q[x] for x in u]); u=u if np.cross(v[1]-v[0],v[2]-v[0])@v[0]<0 else u[::-1]; g.tri(*[q[x] for x in u],A([C[x] for x in u]))
def heaven():     # рассвет: золото у полюса, тёмный край неба, резкие лучи
    g=dome(dots(800,1.75),heaven_sky); rays(g,heaven_sky,40,GOLD,2.5,9.4,.05,.75)
    return None,g
def night_sky(P): t=np.arccos(np.clip(P[:,1],-1,1)); return A([.16,.045,.34])*(np.exp(-t*1.7)*.9)[:,None]+mix([.008,.004,.022],[.003,.001,.01],sm(t,1.,1.9))
def night():      # ночь затмения: чёрное небо, к полюсу стягиваются фиолетовые струи
    g=dome(dots(700,1.75),night_sky); rays(g,night_sky,46,VOID,1.35,9.4,.04,.5); star(g,110,[.8,.55,1.1],1.5); return None,g
# ---- вода ----
PROF=A([(-5.4,0),(-3.7,3.6),(-2.1,7.4),(-.3,10.1),(1.9,11.),(3.9,10.2),(5.,8.4),(5.3,7.1),(4.2,8.1),(2.8,8.),(1.5,6.4),(.8,4.2),(.8,2.2),(1.9,.7),(5.2,.05)])
def bend(m): t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(PROF,axis=0),axis=1))]; return CubicSpline(t/t[-1],PROF)(np.linspace(0,1,m))
def wave():       # стена воды: гребень загибается вперёд, по нему пена
    g=Mesh(); nx,ny=40,30; Q=bend(ny); U=np.linspace(-1,1,nx); n1=noise(13,5.); V=np.zeros((nx,ny,3)); C=np.zeros((nx,ny,3)); r=np.random.default_rng(14); T=np.linspace(0,1,ny); streak=r.uniform(0,1,(nx,));
    for i,u in enumerate(U):
        h=(1-.5*abs(u)**2.4)*(1+.09*np.sin(u*7+1)+.06*np.sin(u*17)); fw=1.4*np.sin(u*4+.5)-3.6*u*u; k=.75+.25*h
        for j in range(ny):
            f,y=Q[j]; V[i,j]=[u*15.2+(0 if j in(0,ny-1) else r.uniform(-.17,.17)),max(0,y*h),-(f*k+fw)]
            t=T[j]; c=SEA(np.interp(t,[0,.25,.42,.52,.58,.72,.86,1],[.98,.86,.6,.28,.26,.46,.7,.86])); s=.5+.5*np.sin(u*52+2.5*np.sin(t*5+u*9)); w=np.clip((s-.72)*3.4,0,1)*np.interp(t,[.5,.6,.85,1],[0,.7,.45,.1])*r.uniform(.6,1)+np.interp(t,[.4,.5,.56,.62],[0,.45,.5,0])*r.uniform(.3,1); C[i,j]=c*(1-w)+A([.8,1.05,1.1])*w
    for i in range(nx-1):
        for j in range(ny-1):
            s=rd.uniform(.88,1.12); a,b,c,d=(i,j),(i+1,j),(i+1,j+1),(i,j+1)
            for t in ((a,b,c),(a,c,d)): k=A([C[x] for x in t]); k=(k*.5+k.mean(0)*.5)*s; g.tri(*[V[x] for x in t][::-1],k[::-1])
    P=[]; lip=int(ny*.5)
    for i in range(nx):   # комья пены и рваные языки с гребня
        for _ in range(4): j=lip+rd.integers(-5,3); P.append((V[i,j]+rd.normal(size=3)*[.3,.25,.35],rd.uniform(.12,.5)))
    for i in range(30): x=rd.uniform(-14,14); P.append((A([x,rd.uniform(6,12.6)*(1-.4*(x/15)**2),-rd.uniform(3.5,9)+3.6*(x/15.2)**2]),rd.uniform(.07,.26)))
    for i in range(70): x=rd.uniform(-15,15); P.append((A([x,rd.uniform(0,.7),-5.+3.6*(x/15.2)**2-1.4*np.sin(x/15.2*4+.5)+rd.uniform(-1.,1.6)]),rd.uniform(.25,.8)))
    for c,s in P: lump(g,c,s,[.72,.98,1.08])
    return None,g
def lump(g,c,s,k):
    n=8; q=np.arange(n)*2.39996; y=1-2*(np.arange(n)+.5)/n; P=np.c_[np.sqrt(1-y*y)*np.cos(q),y,np.sqrt(1-y*y)*np.sin(q)]*rd.uniform(.75,1.2,(n,1)); H=ConvexHull(P).simplices
    for t in H: a,b,d=P[t]; m=np.cross(b-a,d-a); t=t if m@(a+b+d)>0 else t[::-1]; g.tri(*(P[t]*s+c),A(k)*(.72+.34*max(0,unit(m*np.sign(m@(a+b+d)))[1])+rd.uniform(-.06,.06)))
def ice():        # та же волна, схваченная морозом: глыбы вдоль загиба, иглы и сосульки
    b,g=Mesh(),Mesh(); Q=bend(60); tilt=lambda j: np.degrees(np.arctan2(*(Q[min(59,j+2)]-Q[max(0,j-2)])))
    def chunk(at,h,w,lean,sides,seam):
        P,c=spike(h,w,lean,at,sides,rd.uniform(.5,.75))
        try: fs=faces(P,c)
        except Exception: return
        for n,q in fs:
            m=q.mean(0); s=rd.uniform(.62,1.)+.14*n[1]; b.poly(q,A([.62,.86,1.])*s)
            if seam and len(q)>3: k=q+(m-q)*.62; g.poly(k+n*.012,ICE(rd.uniform(.1,.5)))
    for i,u in enumerate(np.linspace(-.93,.93,15)):
        h=(1-.45*abs(u)**2.2)*(1+.09*np.sin(u*7+1)); fw=1.2*np.sin(u*4+.5)-3.4*u*u
        for j in (3,10,17,23,28): f,y=Q[j]; chunk([u*14.6+rd.uniform(-.5,.5),max(0,y*h-1.6),-(f+fw)],rd.uniform(3.6,5.),rd.uniform(.85,1.35),(-(90-abs(90-tilt(j)))*.8+rd.uniform(-9,9),rd.uniform(-10,10),rd.uniform(-12,12)),6,rd.random()<.35)
        f,y=Q[30]; chunk([u*14.6,y*h-.6,-(f+fw)],rd.uniform(3.2,6.2),rd.uniform(.4,.75),(-rd.uniform(72,125),rd.uniform(-14,14),rd.uniform(-10,10)),5,True)
        if i%2: chunk([u*14.4,y*h,-(f+fw)-1.],rd.uniform(2.4,4.4),rd.uniform(.22,.4),(180+rd.uniform(-8,8),0,rd.uniform(-8,8)),5,False)
        chunk([u*14.8,-.2,-(5.+fw)+rd.uniform(-1,1.4)],rd.uniform(1.2,2.8),rd.uniform(.35,.7),(-rd.uniform(15,50),rd.uniform(-20,20),rd.uniform(-20,20)),5,rd.random()<.4)
    return b,g
# ---- воздух ----
def funnel():     # смерч высотой 10: витые ленты вокруг тёмной сердцевины
    g=Mesh(); rad=lambda t: .75+3.7*t**1.55; n=34
    for i in range(9):
        a0=i*2.39996; w=rd.uniform(.35,1.); lo=rd.uniform(0,.25); hi=rd.uniform(.8,1.); tw=rd.uniform(1.1,1.7); k=rd.uniform(.9,1.14); c0=rd.uniform(.12,.55); T=np.linspace(lo,hi,n); W=np.sin(pi*np.linspace(0,1,n))**.6*w*(.35+.9*T); R=[]
        for t,x in zip(T,W): a=a0+t*2*pi*tw; r=rad(t)*k; R.append([A([cos(a)*r,10*t-x*.5,sin(a)*r]),A([cos(a+.05)*(r+x*.16),10*t+x*.05,sin(a+.05)*(r+x*.16)]),A([cos(a)*r*1.02,10*t+x*.5,sin(a)*r*1.02])])
        for j in range(n-1):
            s=rd.uniform(.85,1.12)
            for v,q in ((0,.22),(1,-.08)): g.both(A([R[j][v],R[j+1][v],R[j+1][v+1],R[j][v+1]]),WIND(c0+q+.18*(1-T[j]))*s)
    return None,g
def core():       # тело смерча: тёмный витой раструб, во время показа тает, чтобы было видно, кто внутри
    g=Mesh(); rad=lambda t: .75+3.7*t**1.55; m=9
    for j in range(14):
        for v in range(m): P=lambda j,v: (lambda t,a: A([cos(a)*rad(t)*.72,10*t,sin(a)*rad(t)*.72]))(j/14,v*2*pi/m+j*.55); s=rd.uniform(.7,1.2); g.both(A([P(j,v),P(j+1,v),P(j+1,v+1)]),WIND(.82)*s); g.both(A([P(j,v),P(j+1,v+1),P(j,v+1)]),WIND(.72)*s)
    return None,g
# ---- земля ----
def slabof(b,q,n,th,shade):     # толстая плита: контур q, наружу n
    q=A(q); c=q.mean(0); o=c+(q-c)*rd.uniform(.86,.93)+A(n)*th; s=np.cross(q[1]-q[0],q[2]-q[0])@n; q,o=(q,o) if s>0 else (q[::-1],o[::-1]); b.poly(o,shade); b.poly(q[::-1],shade*.45)
    for i in range(len(q)): j=(i+1)%len(q); b.poly(A([q[i],q[j],o[j],o[i]]),shade*.7)
def shell(up):    # половина пасти зверя, морда смотрит в небо. +Z: темя у верхней, горло у нижней. Ноль у шеи, высота около 13
    b,g=Mesh(),Mesh(); sg=1. if up else -1.
    # по высоте t: полуширина, выступ наружу. Затылок широкий, переносица ниже, у ноздрей горб
    T=[0,.16,.32,.45,.6,.78,.92,1.]; W=CubicSpline(T,[4.3,4.9,4.7,3.9,2.9,2.5,2.2,1.2] if up else [4.,4.5,4.1,3.4,2.6,2.2,1.8,.9]); D=CubicSpline(T,[4.6,5.2,5.0,3.9,2.7,2.35,2.5,1.2] if up else [4.2,4.5,4.0,3.2,2.3,1.9,1.6,.8]); Y=13. if up else 12.
    S=lambda a,t,k=0: A([sin(a)*(float(W(t))+k),Y*t,abs(cos(a))**.8*np.sign(cos(a))*(float(D(t))+k)])
    L=radians(86); m=14
    for i in range(m):      # глотка светится снизу
        for j in range(10): a0,a1=[-L+2*L*(i+x)/m for x in (0,1)]; t0,t1=j*.088,(j+1)*.088; q=A([S(a0,t0),S(a1,t0),S(a1,t1),S(a0,t1)]); g.poly(q,MOSS(.45+rd.uniform(-.06,.06))); k0,k1=[MOSS(np.interp(t,[0,.2,.5,1],[.12,.5,.9,1.])) for t in (t0,t1)]; q=A([S(a0,t0,-.35),S(a1,t0,-.35),S(a1,t1,-.35),S(a0,t1,-.35)]); g.tri(q[0],q[2],q[1],A([k0,k1,k0])); g.tri(q[0],q[3],q[2],A([k0,k1,k1]))
    def horn(at,h,w,lean,shade=1.,k=.35,sides=5): P,c=spike(h,w,lean,at,sides,k); [b.poly(q,shade*(rd.uniform(.78,1.02)+.12*n[1])) for n,q in faces(P,c)]
    def slab_(e,r,up_,th,shade): q=[S(a,t) for a,t in e]; c=A(q).mean(0); slabof(b,q,unit([c[0]/3,up_,c[2]/3]),th,shade)
    rows=[0,.17,.34,.52,.7,.86,1.] ; cnts=[5,5,4,3,3,2]
    for r in range(6):
        cnt=cnts[r]; e=np.linspace(-L,L,cnt+1); e[1:-1]+=rd.uniform(-.07,.07,cnt-1); t0,t1=rows[r],rows[r+1]
        for i in range(cnt):
            a0,a1=e[i],e[i+1]; am=(a0+a1)/2; d=.016
            if up and r==2 and i in (1,2) : continue        # место глаз, между ними переносица
            if up and r==3 and i==1: slab_([(-.34,.33),(0,.3),(.34,.33),(.24,.54),(0,.56),(-.24,.54)],r,.45,1.15,1.)
            slab_([(a0+d,t0+.004),(am,t0-.012),(a1-d,t0+.004),(a1-d,t1+.012),(am,t1+.03),(a0+d,t1+.012)],r,[-.1,.1,.35,.4,.2,.8][r],rd.uniform(.55,1.05)*(1.15-.35*r/5),rd.uniform(.7,1.06))
    for s in (-1,1):        # зубы торчат из десны навстречу другой челюсти, клык самый большой
        for t,h in ((.4,1.3),(.5,2.1),(.6,1.7),(.7,3.3 if up else 2.2),(.8,1.8),(.9,2.7 if not up else 1.9)): p=S(s*L,t,-.05); horn(p+[0,-.1,.55],h*rd.uniform(1.05,1.2)+.5,.3+h*.11,(-84+rd.uniform(-7,7),0,s*rd.uniform(0,9)),1.65,.55)
    for a in (-.75,.0,.75): p=S(a,.985); horn(p-[0,.3,0],rd.uniform(2.,2.6),.42,(-74+rd.uniform(-8,8),0,-a*26),1.65,.55)
    if up:
        for s in (-1,1):
            # глазница: чёрная впадина, в ней узкий горящий глаз, сверху тяжёлая бровь
            c=S(s*.5,.445,.25); n=unit([s*.62,.5,.8]); w=unit(np.cross(n,[1.,0,0])); w=w if w[1]>0 else -w; u=unit(np.cross(w,n)); u=u if u[0]>0 else -u; P=lambda x,y,k=0: c+u*x*s+w*y+n*k
            g.both(A([P(-1.5,-1.3),P(1.7,-1.5),P(2.1,.5),P(.4,.95),P(-1.5,.7)]),A([.0,.0,.0])+.004)
            g.both(A([P(-1.05,.55,.3),P(.1,.05,.42),P(1.3,-.55,.3),P(1.45,.1,.3),P(.2,.62,.42),P(-.75,.82,.3)]),MOSS(.1)); g.both(A([P(.05,-.02,.5),P(.5,.05,.5),P(.42,.55,.5),P(.0,.6,.5)]),MOSS(.0))
            slabof(b,[P(-1.75,.3),P(.1,-.42),P(1.9,-1.3),P(2.3,-2.3),P(.2,-1.75),P(-1.7,-.8)],n,1.7,1.08)      # бровь со стороны затылка, злая складка к переносице
            slabof(b,[P(-1.6,.95),P(.2,1.),P(1.9,.45),P(2.1,1.5),P(.3,1.9),P(-1.3,1.7)],n,.75,.86)
            horn(S(s*.62,.3,.2),6.4,.95,(118,0,-s*26),1.12,.3,6); horn(S(s*1.05,.27,.1),4.6,.7,(104,0,-s*52),1.05,.3); horn(S(s*1.3,.38,.1),2.8,.5,(86,0,-s*66),1.05)
            p=S(s*.42,.915,.62); g.both(A([p+[-.2*s,-.35,.05],p+[.3*s,-.5,-.1],p+[.35*s,.15,-.15],p+[.0,.4,.0]]),MOSS(.42)); horn(S(s*.5,.84,.2),1.3,.5,(40,0,-s*30),1.05)
        for t,h in ((.12,2.4),(.25,2.1),(.6,1.2),(.7,1.),(.8,.9)): horn(S(0,t,.35),h,.5,(72,0,rd.uniform(-6,6)),1.1)
    else:
        for a,t in ((-.8,.2),(-.3,.3),(.35,.24),(.85,.33),(-.45,.5),(.5,.55),(0,.75)): horn(S(a,t,.4),rd.uniform(1.5,2.6),.45,(98,degrees_(a),0),1.05)
    return b,g
degrees_=lambda a: a*180/pi
jaw=lambda: shell(True)
chin=lambda: shell(False)
# ---- свет ----
def halo():       # золотой обод радиусом 5 в плоскости XY: деления, камни, светлая внутренняя кромка
    b,g=Mesh(),Mesh(); n=60; P=lambda i,r,z: A([cos(2*pi*i/n)*r,sin(2*pi*i/n)*r,z])
    for i in range(n):
        s=1.05 if i%5 else .72
        for z in (1,-1): q=A([P(i,4.55,z*.1),P(i+1,4.55,z*.1),P(i+1,4.8,z*.24),P(i,4.8,z*.24)]); r=A([P(i,4.8,z*.24),P(i+1,4.8,z*.24),P(i+1,5.1,z*.12),P(i,5.1,z*.12)]); [b.poly(x if z>0 else x[::-1],s*k*rd.uniform(.94,1.05)) for x,k in ((q,.92),(r,1.05))]; u=A([P(i,4.38,z*.05),P(i+1,4.38,z*.05),P(i+1,4.55,z*.11),P(i,4.55,z*.11)]); g.poly(u if z>0 else u[::-1],GOLD(.1))
        b.poly(A([P(i,5.1,-.12),P(i+1,5.1,-.12),P(i+1,5.1,.12),P(i,5.1,.12)]),s*.8); g.poly(A([P(i,4.38,-.05),P(i+1,4.38,-.05),P(i+1,4.38,.05),P(i,4.38,.05)])[::-1],GOLD(.05))
    for i in range(24):     # лучи наружу: длинные и короткие
        a=i*n/24+n/48; L=(1.7 if i%6==0 else 1. if i%2==0 else .5); w=.32 if i%2==0 else .16; c,s=cos(2*pi*a/n),sin(2*pi*a/n); f=lambda r,x,z: A([c*r-s*x,s*r+c*x,z]); m=g if i%2 else b; k=GOLD(.18) if i%2 else 1.
        for z in (1,-1):
            for x in (1,-1): q=A([f(5.08,0,z*.16),f(5.08+L*.35,x*w,0),f(5.08+L,0,0)]); m.poly(q if z*x>0 else q[::-1],k*A(1. if x>0 else .8))
    for i in range(12):
        a=i*n/12; c=P(a,4.82,0)
        for z in (1,-1): R=[c+A([cos(v)*.17,sin(v)*.17,z*.22]) for v in np.arange(6)*pi/3]; t=c+[0,0,z*.36]; [g.poly(A([R[v],R[(v+1)%6],t]) if z>0 else A([R[(v+1)%6],R[v],t]),GOLD(.0+.1*(v%2))) for v in range(6)]
    return b,g
def lance():      # копьё света остриём вниз, длина 10: гранёное перо, крылья-усики, древко с кольцами
    b,g=Mesh(),Mesh()
    def lathe(m,rows,k,f,sq=1.):
        R=[[A([cos(a)*r,y,sin(a)*r*sq]) for a in np.arange(k)*2*pi/k+pi/k*(k!=4)] for y,r in rows]
        for i in range(len(rows)-1):
            for j in range(k): z=(j+1)%k; m.poly(A([R[i][j],R[i+1][j],R[i+1][z],R[i][z]]),f(i,j))
    lathe(b,[(0,.0),(1.3,.46),(2.7,.82),(3.7,.5),(4.35,.24)],4,lambda i,j: [1.08,.74,1.,.68][j]*rd.uniform(.95,1.04),.42)
    for z in (1,-1): q=A([[0,.5,z*.12],[.13,2.4,z*.4],[0,3.9,z*.27],[-.13,2.4,z*.4]]); g.poly(q if z>0 else q[::-1],A([GOLD(0),GOLD(.12),GOLD(.2)]))
    for s in (1,-1):
        for z in (1,-1): L=A([[.2*s,4.2,z*.12],[1.35*s,5.0,0],[1.85*s,6.3,0],[1.05*s,5.45,z*.05],[.2*s,4.75,z*.12]]); b.poly(L if z*s>0 else L[::-1],1. if z>0 else .8); M=A([[.2*s,4.8,z*.08],[.75*s,5.4,0],[.95*s,6.2,0],[.18*s,5.25,z*.08]]); g.poly(M if z*s>0 else M[::-1],GOLD(.15))
    lathe(b,[(4.2,.3),(4.5,.4),(4.9,.3),(5.1,.15),(8.9,.12),(9.05,.26),(9.3,.26),(10.,.0)],6,lambda i,j: rd.uniform(.75,1.05))
    for y in (5.8,6.9,8.): lathe(g,[(y,.13),(y+.09,.23),(y+.2,.23),(y+.29,.13)],6,lambda i,j: GOLD(.12))
    return b,g
# ---- тень ----
def iris():       # глаз лицом к +Z, радиус 5: чёрная щель, раскалённый ободок, волокна
    g=Mesh(); n=72; K=[0,.05,.13,.24,.37,.52,.68,.82,.92,1.]; H=[.0,.02,.1,.25,.34,.46,.55,.66,.86,1.]; a=np.arange(n)*2*pi/n; fib=rd.uniform(-.13,.13,n)
    def P(i,k): c,s=cos(a[k%n]),sin(a[k%n]); sx,sy=.5*np.sign(c)*abs(c)**1.6,3.5*s; x,y=sx+(5*c-sx)*K[i],sy+(5*s-sy)*K[i]; return A([x,y,(max(0,26-x*x-y*y))**.5*.42])
    for k in range(n): m=A([0,P(0,k)[1],P(0,k)[2]]); o=A([0,P(0,k+1)[1],P(0,k+1)[2]]); q=A([m,P(0,k),P(0,k+1),o]); [g.tri(*(t if np.cross(t[1]-t[0],t[2]-t[0])[2]>0 else t[::-1]),A([.0,.0,.0])) for t in (q[[0,1,2]],q[[0,2,3]])]
    for i in range(len(K)-1):
        for k in range(n): c=lambda i,k: VOID(H[i]+(fib[k%n] if 2<i<8 else 0)); q=[P(i,k),P(i+1,k),P(i+1,k+1),P(i,k+1)]; s=rd.uniform(.9,1.1); g.tri(q[0],q[1],q[2],A([c(i,k),c(i+1,k),c(i+1,k+1)])*s); g.tri(q[0],q[2],q[3],A([c(i,k),c(i+1,k+1),c(i,k+1)])*s)
    return None,g
def lid():        # веко: верхняя половина луны, по нижнему краю шипы. Нижнее веко то же, перевёрнутое
    g=Mesh(); n1=noise(15,1.1); n2=noise(16,2.6); L=unit([.45,.55,.75]); nu,nv=52,18; P=np.zeros((nu+1,nv+1,3)); cr=[(unit(rd.normal(size=3)*[1,1,1]+[0,.5,.6]),rd.uniform(.12,.3)) for _ in range(18)]
    for i in range(nu+1):
        for j in range(nv+1): f=2*pi*(i%nu)/nu; e=pi/2*(j/nv); d=A([cos(e)*cos(f),sin(e),cos(e)*sin(f)]); r=5.75+.06*n2(d); r-=sum(.16*np.exp(-(np.arccos(np.clip(d@c,-1,1))/w)**4) for c,w in cr); P[i,j]=d*r
    for i in range(nu):
        for j in range(nv):
            for t in ((P[i,j],P[i,j+1],P[i+1,j+1]),(P[i,j],P[i+1,j+1],P[i+1,j])):
                t=A(t); m=np.cross(t[1]-t[0],t[2]-t[0])
                if np.linalg.norm(m)<1e-6: continue
                t=t if m@t.mean(0)>0 else t[::-1]; m=unit(np.cross(t[1]-t[0],t[2]-t[0])); d=unit(t.mean(0)); dark=min([1.]+[.62 for c,w in cr if np.arccos(np.clip(d@c,-1,1))<w*.8]); s=(.12+.95*max(0,m@L))*(.82+.18*n1(t.mean(0)))*dark*rd.uniform(.94,1.06); k=A([.5,.36,.7])*s; k=k*np.interp(d[1],[0,.16],[.45,1])+A([.4,.1,.8])*np.interp(d[1],[0,.07],[.8,0]); g.poly(t,k); g.poly(t[::-1]*.97,A([.03,.01,.06]))
    for i in range(30):
        f=2*pi*(i+rd.uniform(-.2,.2))/30; d=A([cos(f),0,sin(f)]); u=A([-sin(f),0,cos(f)]); h=rd.uniform(.35,.95); w=rd.uniform(.16,.3); a,b_,c,t=d*5.95+[0,.35,0],d*5.6+u*w+[0,.25,0],d*5.6-u*w+[0,.25,0],d*(5.75+.15)+[0,-h,0]
        for q in ((a,b_,t),(a,t,c),(b_,c,t)): g.both(A(q),A([.13,.05,.24])*rd.uniform(.7,1.4))
    return None,g
def tendril():    # щупальце тени высотой 8: гнётся к -Z, снаружи шипы, внутри светится жила
    b,g=Mesh(),Mesh(); n=22; T=np.linspace(0,1,n); c=np.c_[.35*np.sin(T*5),8*T**.92-1.1*np.clip(T-.72,0,1)**2*14,1.5*np.sin(T*2.6)-5.2*T**2.4]; r=.62*(1-T)**.75+.015; m=6; d=np.gradient(c,axis=0); R=[]
    for i in range(n): f=unit(d[i]); x=unit(np.cross(f,[0,0,1]) if abs(f[2])<.9 else np.cross(f,[0,1,0])); y=np.cross(x,f); R.append([c[i]+(x*cos(v)+y*sin(v))*r[i]*rd.uniform(.88,1.1) for v in np.arange(m)*2*pi/m+T[i]*.8])
    for i in range(n-1):
        for v in range(m): z=(v+1)%m; q=A([R[i][v],R[i+1][v],R[i+1][z],R[i][z]]); s=np.cross(q[1]-q[0],q[2]-q[0])@(q.mean(0)-c[i]); b.poly(q if s>0 else q[::-1],rd.uniform(.55,1.))
        f=unit(d[i]); inn=unit(np.cross(A([1.,0,0]),f)); inn=inn if inn[2]<0 else -inn
        if i%2==0 and i<n-3: o=c[i]-inn*r[i]*.8; t=o-inn*(r[i]*1.5+.16)+f*.35; e=A([1.,0,0])*r[i]*.4; h=f*r[i]*.7; [b.both(A(q),rd.uniform(.9,1.3)) for q in ((o-e,o+h,t),(o+h,o+e,t),(o+e,o-h,t),(o-h,o-e,t))]
        p,q=c[i]+inn*r[i]*1.03,c[i+1]+(lambda j: j if j[2]<0 else -j)(unit(np.cross(A([1.,0,0]),unit(d[i+1]))))*r[i+1]*1.03; w0,w1=r[i]*.34,r[i+1]*.34; g.both(A([p-[w0,0,0],p+[w0,0,0],q+[w1,0,0],q-[w1,0,0]]),VOID(.12+.45*T[i]))
    return b,g
def puddle():     # лужа тьмы радиусом 5: рваный край, по кромке свет
    g=Mesh(); n=64; a=np.arange(n)*2*pi/n; R=4.1+.45*np.sin(a*5+1)+.3*np.sin(a*9+2)+np.where(np.arange(n)%4==0,rd.uniform(.2,.95,n),0); P=lambda k,s,y: A([cos(a[k%n])*R[k%n]*s,y,sin(a[k%n])*R[k%n]*s])
    for k in range(n): g.poly(A([P(k,0,.05),P(k+1,.9,.05),P(k,.9,.05)]),A([.004,.0,.012])); q=A([P(k,.9,.05),P(k+1,.9,.05),P(k+1,1,.03),P(k,1,.03)]); g.poly(q,VOID(.35+.2*(k%3)/3)); 
    return None,g
def pool():       # вода на полу радиусом 5: грани ряби, пена по краю
    g=Mesh(); K=[0,1.2,2.4,3.5,4.4,5.]; n=26; r=np.random.default_rng(31); R=[[A([cos(q)*k*r.uniform(.94,1.06),.04+(r.uniform(0,.22) if 0<k<5 else 0),sin(q)*k*r.uniform(.94,1.06)]) for q in (np.arange(n)+.5*(i%2))*2*pi/n] for i,k in enumerate(K)]
    for i in range(5):
        for k in range(n):
            j=(k+1)%n
            for t in ((R[i][k],R[i+1][j],R[i+1][k]),(R[i][k],R[i][j],R[i+1][j])):
                t=A(t); m=np.cross(t[1]-t[0],t[2]-t[0])
                if np.linalg.norm(m)<1e-6: continue
                t=t if m[1]>0 else t[::-1]; c=ICE(.72+r.uniform(-.14,.14)) if i<4 else ICE(r.uniform(.1,.4)); g.tri(*t,c)
    return None,g
def orb():        # гранёный шар радиусом 5, середина светлее края не бывает: красится целиком
    g=Mesh(); P=dots(130,1.6,130); P/=np.linalg.norm(P,axis=1)[:,None]
    for t in ConvexHull(P).simplices: a,b,c=P[t]; t=t if np.cross(b-a,c-a)@(a+b+c)>0 else t[::-1]; g.tri(*(P[t]*5),A([1.,1.,1.])*rd.uniform(.82,1.08))
    return None,g
def grey(f):
    def run(): old=F.hot; F.hot=GREY; r=f(); F.hot=old; return r
    return run
ALL=dict(Aurora=aurora,Vortex=vortex,Cave=cave,Heaven=heaven,Night=night,Wave=wave,Ice=ice,Funnel=funnel,Core=core,Jaw=jaw,Chin=chin,Halo=halo,Lance=lance,Iris=iris,Lid=lid,Tendril=tendril,Puddle=puddle,Pool=pool,Orb=orb,Jet=grey(F.flame),Fissure=grey(F.rift),Pit=grey(F.crater))
if __name__=='__main__':
    root,names=sys.argv[1],sys.argv[2:] or list(ALL)
    for k in names: s=sum(map(ord,k)); globals()['rd']=F.rd=np.random.default_rng(s); F.write(root,{k:ALL[k]},'scene_meshes.py')
