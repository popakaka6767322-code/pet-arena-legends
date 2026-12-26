# sign_meshes.py папка_src/shared [имена...]: предметы для своих ударов существ (Scenes/Signs), построенные из граней -> Props/Fx*.luau. Цвета сразу в точках.
# Вперёд -Z, вверх +Y, около 10 в длину. У того, что встаёт или падает, ноль внизу, у летящего в середине.
import sys; import scene_meshes as S; from scene_meshes import *
FIRE=lambda k: F.hot(k); STONE=ramp([1.02,.98,.86],[.74,.7,.58],[.42,.4,.32],[.2,.19,.15],[.07,.065,.05]); IRON=ramp([.95,1.,1.05],[.5,.55,.62],[.25,.27,.32],[.1,.11,.14],[.03,.035,.05]); BARK=ramp([.9,.8,.5],[.5,.38,.2],[.27,.19,.1],[.13,.085,.045],[.05,.03,.02])
def paint(m,f):     # серые доли -> цвета
    m.c=[c if np.size(c)>1 else f(float(c)) for c in m.c]; return m
def solid(P,at,col,hot=None,gap=.1,thick=.08,b=None,g=None,skip=0.):     # гранёное тело: пластины цвета col, в щелях свет
    x,y=Mesh(),Mesh(); plates(P,at,gap,thick,x,y,skip); paint(x,lambda k: col(.98-.62*k)); paint(y,lambda k: (hot or col)(.12)); b.t+=x.t; b.c+=x.c; g.t+=y.t; g.c+=y.c
def lathe(m,rows,k,f,at=(0,0,0),rot=(0,0,0),sq=1.,off=0.):     # тело вращения: rows = (высота, радиус)
    R=[[turn(A([cos(a)*r,y,sin(a)*r*sq]),*rot)+at for a in np.arange(k)*2*pi/k+off] for y,r in rows]
    for i in range(len(rows)-1):
        for j in range(k):
            z=(j+1)%k; q=A([R[i][j],R[i+1][j],R[i+1][z],R[i][z]]); q=q[[0,1,2]] if rows[i][1]<1e-6 else q[[0,1,3]] if rows[i+1][1]<1e-6 else q; m.poly(q,f(i,j)*(1. if np.size(f(i,j))==1 else 1.))
def box(c,s,rot=(0,0,0),bev=.12):     # брусок со срезанными рёбрами, как набор плоскостей
    P=[]; s=A(s,float)/2
    for a in range(3):
        for q in (1,-1): n=np.zeros(3); n[a]=q; P.append((n,s[a]*rd.uniform(.97,1.)))
    for x in (1,-1):
        for y in (1,-1): n=unit((x,y,0)); P.append((n,n@A([x*s[0],y*s[1],0])-bev)); n=unit((0,x,y)); P.append((n,n@A([0,x*s[1],y*s[2]])-bev)); n=unit((x,0,y)); P.append((n,n@A([x*s[0],0,y*s[2]])-bev))
    return [(turn(n,*rot),d+turn(n,*rot)@A(c,float)) for n,d in P],c
def limb(path,r,col,hot,k=7,thorn=0,b=None,g=None,suck=False,vein=True):     # ветвь, щупальце, корень: path точки, r радиусы
    c=A(path,float); n=len(c); d=np.gradient(c,axis=0); R=[]; x=unit(np.cross(unit(d[0]),[0,0,1.]))
    for i in range(n): f=unit(d[i]); x=unit(x-f*(x@f)); y=np.cross(x,f); R.append([c[i]+(x*cos(v)+y*sin(v))*r[i]*rd.uniform(.86,1.12) for v in np.arange(k)*2*pi/k+i*.35])
    for i in range(n-1):
        for v in range(k):
            z=(v+1)%k
            for q in ((R[i][v],R[i+1][v],R[i+1][z]),(R[i][v],R[i+1][z],R[i][z])):
                q=A(q); s=np.cross(q[1]-q[0],q[2]-q[0])@(q.mean(0)-(c[i]+c[i+1])/2); q=q if s>0 else q[::-1]
                if vein and (v+i*2)%k==0 and not (suck and i%3): g.tri(*q,hot(.12+.4*i/n))
                else: b.tri(*q,col(rd.uniform(.38,.8)))
        if thorn and i%thorn==0 and i<n-2:
            for e in range(2):
                a=rd.uniform(0,2*pi) if not suck else -pi/2+(e-.5)*1.1; f=unit(d[i]); u=unit(np.cross(f,[0,0,1.])); w=np.cross(u,f); o=u*cos(a)+w*sin(a); p=c[i]+o*r[i]*.8; L=r[i]*1.7+.15; s=np.cross(o,f)*r[i]*.4; h=f*r[i]*.4; t=p+o*L+f*L*.5
                if suck:     # присоски внутри изгиба, плавник по спине
                    x=unit(np.cross(o,f)); C=c[i]+o*r[i]; ring=lambda R,H: A([C+o*H*r[i]+(x*cos(v)+f*sin(v))*R*r[i] for v in np.arange(7)*2*pi/7]); O,I,T=ring(.46,-.1),ring(.4,.22),ring(.24,.12)
                    for z in range(7): y=(z+1)%7; b.both(A([O[z],O[y],I[y],I[z]]),col(.95)); b.both(A([I[z],I[y],T[y],T[z]]),col(.62))
                    g.poly(T,hot(.18)); g.poly(T[::-1],hot(.18))
                    if e: B=c[i]+unit(w)*r[i]*.85; b.both(A([B-f*r[i]*.9,B+f*r[i]*1.1,B+unit(w)*r[i]*1.+f*r[i]*1.5]),col(.3))
                else: [b.both(A(q),col(rd.uniform(.12,.4))) for q in ((p-s,p+h,t),(p+h,p+s,t),(p+s,p-h,t),(p-h,p-s,t))]
def two(): return Mesh(),Mesh()
def curl(n=20,h=8.,lean=5.2,wob=.35,r=.62): T=np.linspace(0,1,n); return np.c_[wob*np.sin(T*5),h*T**.92-1.1*np.clip(T-.72,0,1)**2*14,1.5*np.sin(T*2.6)-lean*T**2.4],r*(1-T)**.75+.015
# ---- воздух ----
def arrow():      # стрела бури: длинное гранёное остриё, светлое древко, три пера
    b,g=two(); R=(-90,0,0)      # верх становится вперёд
    lathe(b,[(2.4,.0),(2.5,.9),(3.3,1.7),(5.3,.8),(7.4,.0)],4,lambda i,j: WIND([.2,.55,.3,.68][j]),rot=R,sq=.5); lathe(g,[(-6.6,.0),(-6.4,.3),(2.6,.3),(2.7,.0)],5,lambda i,j: WIND(.14),rot=R)
    for s in (1,-1):
        for z in (1,-1): q=turn(A([[1.*s,2.9,.05*z],[3.1*s,.9,0],[2.2*s,3.,0],[1.2*s,4.3,.1*z]]),*R); b.both(q,WIND(.35)); m=turn(A([[0,3.1,.75*z],[.3,4.3,.62*z],[0,6.6,.2*z],[-.3,4.3,.62*z]]),*R); g.both(m,WIND(.03))
    for a in range(3):
        for t,w,h in ((-6.8,2.4,.3),(-5.8,2.1,.45),(-4.7,1.6,.6)): q=A([[.25,t,0],[w,t-1.5,0],[w*.92,t-.3,0],[.25,t+1.7,0]]); q=turn(turn(q,0,a*120+90,0),*R); b.both(q,WIND(h))
    for y in (-3.6,-1.2,1.2): lathe(b,[(y,.3),(y+.12,.62),(y+.5,.62),(y+.62,.3)],6,lambda i,j: WIND(rd.uniform(.4,.7)),rot=R)
    return b,g
def lamp():       # лампа джинна: гранёное брюхо, изогнутый носик вперёд, ручка, крышка со светом
    b,g=two(); c=lambda i,j: GOLD(rd.uniform(.3,.72)); lathe(b,[(-2.6,.0),(-2.55,1.5),(-2.2,1.6),(-1.8,.6),(-1.4,.7)],10,c); lathe(b,[(-1.4,.7),(-.7,2.4),(.1,2.9),(.8,2.3)],12,c); lathe(g,[(.8,2.3),(.86,2.42),(1.02,2.42),(1.08,2.2)],12,lambda i,j: WIND(.05)); lathe(b,[(1.08,2.2),(1.7,1.4),(2.1,.5),(2.5,.62),(2.9,.35),(3.4,.0)],12,c)
    T=np.linspace(0,1,9); p=np.c_[0*T,-.5+2.3*T**1.8,-2.4-3.8*T]; limb(p,.85*(1-T)+.32,GOLD,WIND,8,b=b,g=g,vein=False); lathe(g,[(0,.34),(.5,.5),(1.4,.3),(2.3,.0)],6,lambda i,j: WIND(.02+.12*i),at=p[-1],rot=(-50,0,0))
    a=np.linspace(-1.9,1.9,11); limb(np.c_[0*a,.35+1.5*np.sin(a)*.9,2.3+1.7*np.cos(a)*.9+.4],np.full(11,.22),GOLD,WIND,6,b=b,g=g,vein=False)
    for i in range(6): q=turn(A([[0,-.55,-2.86],[.38,0,-2.98],[0,.5,-2.72],[-.38,0,-2.98]]),0,30+i*60,0); g.both(q*[1.02,1,1.02],WIND(.08))
    return b,g
def leaf():       # лист-клинок: жила светится, края зубчатые. Остриё вверх, плоскость XY
    b,g=two(); n=11; y=np.linspace(-4.5,5.5,n); w=2.*np.sin(np.linspace(.12,1,n)*pi)**.75; w[-1]=0; z=lambda x,y: -.12*y*y*.18+abs(x)*.28; P=lambda i,k: A([w[i]*k*(1.18 if abs(k)==1 and i%2 else 1),y[i]+abs(k)*.55*(abs(k)==1)*(i%2),z(w[i]*k,y[i])])
    for i in range(n-1):
        for s in (1,-1):
            for a,c in ((.06,.55),(.55,1.)): q=A([P(i,s*a),P(i+1,s*a),P(i+1,s*c),P(i,s*c)]); b.both(q,MOSS(rd.uniform(.35,.62)+(.12 if s>0 else 0)))
            q=A([P(i,s*.55),P(min(n-1,i+1),s*.97),P(min(n-1,i+1),s*.9)+[0,-.12,0]])+[0,0,-.03]; g.both(q,WIND(.2))
        g.both(A([P(i,-.07),P(i,.07),P(i+1,.07),P(i+1,-.07)])+[0,0,-.04],WIND(.06))
    limb(np.c_[[0,.1,.3],[-4.4,-5.4,-6.4],[-.4,-.6,-1.]],[.16,.13,.08],MOSS,WIND,5,b=b,g=g,vein=False); return b,g
def island():     # летающий остров: сверху трава и башня, снизу каменный клин
    b,g=two(); P=[(A([0,1.,0]),7.6)]
    for i in range(9): a=i*2*pi/9+rd.uniform(-.2,.2); n=unit((cos(a),-.75+rd.uniform(-.15,.15),sin(a))); P.append((n,n@A([cos(a)*4.3,6.8,sin(a)*4.3])*rd.uniform(.95,1.02)))
    for i in range(6): a=i*pi/3+.3; n=unit((cos(a),-.33,sin(a))); P.append((n,n@A([cos(a)*4.4,7.2,sin(a)*4.4])))
    solid(P,(0,5.5,0),STONE,WIND,.16,.16,b,g)
    for i in range(11): a=i*2.4; r=rd.uniform(.4,3.2); P,c=spike(rd.uniform(1.2,2.),rd.uniform(.7,1.2),(rd.uniform(-8,8),0,rd.uniform(-8,8)),(cos(a)*r,7.5,sin(a)*r),6,.3); x,y=two(); plates(P,c,.03,.03,x,y); paint(x,lambda k: MOSS(1.-.55*k)); b.t+=x.t; b.c+=x.c
    for x,z,h in ((.6,.2,3.4),(-1.8,1.1,2.),(2.1,-1.5,1.5)): solid(*box((x,7.6+h/2,z),(1.1,h,1.1),bev=.14),STONE,WIND,.08,.06,b,g); lathe(b,[(7.6+h,.95),(7.6+h+1.5,.0)],4,lambda i,j: WIND([.5,.7,.55,.8][j]),at=(x,0,z),off=pi/4)
    for i in range(5): a=i*1.3+.5; P,c=spike(rd.uniform(2.,3.4),.55,(180,0,0),(cos(a)*1.7,3.6,sin(a)*1.7),6); solid(P,c,STONE,WIND,.07,.06,b,g)
    return b,g
# ---- земля ----
def petal():      # каменный лепесток: плита, загнутая к -Z, с рваным остриём
    b,g=two(); T=np.linspace(0,1,6)
    for i in range(5):
        t=(T[i]+T[i+1])/2; w=2.5*np.sin(pi*(.16+.8*t))**.8; y=8.6*t; z=1.5*sin(t*2.7)-3.6*t**2.4; P,c=box((0,y,z),(w*2,2.1,.75),(-(10-62*t**1.5)*-1 if 0 else -62*t**1.7+14,0,rd.uniform(-4,4)),.22); solid(P,c,STONE,MOSS,.1,.09,b,g)
    P,c=spike(2.4,1.,(-70,0,0),(0,8.4,-1.6),6); solid(P,c,STONE,MOSS,.08,.07,b,g)
    for s in (1,-1): P,c=spike(3.2,.6,(4,0,-24*s),(1.5*s,.1,.5),6); solid(P,c,MOSS,MOSS,.07,.06,b,g)
    return b,g
def peak():       # гора: пучок скал, вершина светится
    b,g=two()
    for h,w,l,a in ((10.5,2.2,(2,0,3),(0,0,0)),(7.4,1.7,(10,20,-15),(1.6,0,.4)),(6.6,1.6,(-12,0,13),(-1.6,0,-.5)),(5.4,1.5,(20,0,8),(-.4,0,1.8)),(4.8,1.4,(-22,0,-6),(.5,0,-1.8)),(3.2,1.1,(8,0,30),(-3.,0,.7)),(3.,1.1,(-6,0,-32),(3.,0,-.6)),(2.4,1.,(-34,0,10),(-.8,0,-3.))): P,c=spike(h,w,l,a,7,.5); solid(P,c,STONE,MOSS,.13,.13,b,g)
    return b,g
def cart():       # вагонетка с рудой: ноль в середине
    b,g=two(); W=2.1; q=lambda x,y,z: A([x,y,z],float); B=[q(-1.5,-1.6,3.2),q(1.5,-1.6,3.2),q(1.5,-1.6,-3.2),q(-1.5,-1.6,-3.2)]; U=[q(-W,1.5,4.),q(W,1.5,4.),q(W,1.5,-4.),q(-W,1.5,-4.)]
    for i in range(4):
        j=(i+1)%4; n=unit(np.cross(B[j]-B[i],U[i]-B[i])); m=5 if i%2 else 3
        for k in range(m): e=lambda p,t: p+(t); a0,a1=(k+.04)/m,(k+.96)/m; p=A([B[i]+(B[j]-B[i])*a0,B[i]+(B[j]-B[i])*a1,U[i]+(U[j]-U[i])*a1,U[i]+(U[j]-U[i])*a0]); slabof(b,p,n,.22,BARK(rd.uniform(.3,.62)))
        for y0,y1 in ((.04,.18),(.82,1.)): p=A([B[i]+(U[i]-B[i])*y0,B[j]+(U[j]-B[j])*y0,B[j]+(U[j]-B[j])*y1,B[i]+(U[i]-B[i])*y1])+n*.24; slabof(b,p,n,.16,IRON(.45))
        g.both(A([B[i],B[j],U[j],U[i]]),MOSS(.35))
    b.both(A(B),BARK(.8))
    for i in range(15): a=i*2.4; r=rd.uniform(0,1.5); P,c=spike(rd.uniform(1.6,3.1),rd.uniform(.45,.8),(rd.uniform(-28,28),0,rd.uniform(-28,28)),(cos(a)*r,.6,sin(a)*r*1.9),6); solid(P,c,MOSS if i%3 else STONE,MOSS,.06,.05,b,g)
    for x in (1.75,-1.75):
        for z in (2.1,-2.1): lathe(b,[(-.3,.0),(-.3,1.15),(-.15,1.3),(.15,1.3),(.3,1.15),(.3,.0)],10,lambda i,j: IRON(rd.uniform(.35,.65)),at=(x,-2.1,z),rot=(0,0,90)); lathe(g,[(-.36,.0),(-.36,.4),(.36,.4),(.36,.0)],6,lambda i,j: MOSS(.1),at=(x,-2.1,z),rot=(0,0,90))
    return b,g
def wall():       # стена лабиринта: каменные блоки, в швах свет, сверху рога
    b,g=two(); y=0.
    for r,h in enumerate((2.3,2.1,2.2,1.9)):
        n=3 if r%2 else 4; xs=np.linspace(-3.6,3.6,n+1); xs[1:-1]+=rd.uniform(-.3,.3,n-1)
        for i in range(n): P,c=box(((xs[i]+xs[i+1])/2,y+h/2,rd.uniform(-.1,.1)),(xs[i+1]-xs[i]-.12,h-.12,1.7),bev=.16); solid(P,c,STONE,MOSS,.07,.07,b,g)
        y+=h
    for x in (-2.8,0,2.8): solid(*box((x,y+.6,0),(1.5,1.2,1.4),bev=.2),STONE,MOSS,.07,.07,b,g)
    g.both(A([[-3.4,.2,-.4],[3.4,.2,-.4],[3.4,y-.2,-.4],[-3.4,y-.2,-.4]]),MOSS(.2)); return b,g
def root(): b,g=two(); p,r=curl(22,8.4,5.4,.5,.85); limb(p,r,BARK,MOSS,7,3,b,g); [limb(p[k]+np.c_[s*np.linspace(0,1.8,5),np.linspace(0,1.6,5)**1.3,-np.linspace(0,.7,5)],np.linspace(.3,.04,5),BARK,MOSS,5,b=b,g=g,vein=False) for k,s in ((6,1),(9,-1),(13,1))]; return b,g
# ---- огонь ----
def volcano():    # вулкан: гранёный конус, жерло и потоки лавы
    b,g=two(); k=13; H=[(0,6.2),(1.6,5.),(3.4,3.7),(5.4,2.7),(7.2,2.1)]; R=[[A([cos(a)*r*(q:=rd.uniform(.9,1.12)),y+rd.uniform(-.25,.25)*(y>0),sin(a)*r*q]) for a in (np.arange(k)+.5*(i%2))*2*pi/k] for i,(y,r) in enumerate(H)]; lava={0,4,9}
    for i in range(4):
        for j in range(k):
            z=(j+1)%k; qs=((R[i][j],R[i+1][j],R[i+1][z]),(R[i][j],R[i+1][z],R[i][z])) if not i%2 else ((R[i][j],R[i+1][j],R[i][z]),(R[i][z],R[i+1][j],R[i+1][z]))
            for n,q in enumerate(qs):
                q=A(q)
                if j in lava and n==(i%2): g.tri(*q,FIRE(.15+.1*(4-i)*.5))
                else: b.tri(*q,A(IRON(rd.uniform(.45,.85)))*[1.25,.85,.75])
    T=R[4]; c=A([0,5.9,0])
    for j in range(k): z=(j+1)%k; g.tri(T[j]*[.9,1,.9],c,T[z]*[.9,1,.9],A([FIRE(.3),FIRE(.02),FIRE(.3)])); b.both(A([T[j],T[z],T[z]*[.9,1,.9]+[0,.35,0],T[j]*[.9,1,.9]+[0,.35,0]]),A(IRON(.5))*[1.3,.8,.7])
    for i in range(7): a=i*.9+.3; P,q=spike(rd.uniform(1.6,3.),.7,(rd.uniform(-10,10),0,rd.uniform(-10,10)),(cos(a)*5.2,0,sin(a)*5.2),6); solid(P,q,lambda k: A(IRON(k))*[1.25,.85,.75],FIRE,.08,.07,b,g)
    return b,g
def twister(): old=S.WIND; S.WIND=lambda k: FIRE(np.clip(k*1.05,0,1)); r=S.funnel(); S.WIND=old; return r
# ---- вода ----
def fist():       # каменный кулак голема снизу вверх: предплечье, кисть, четыре согнутых пальца, большой палец поверх. Пальцы смотрят на -Z
    b,g=two(); lit=lambda k: STONE(max(0,k*.8-.12))
    def put(at,size,rot=(0,0,0),bev=.2,cuts=5,glow=False):     # валун: брусок, у которого сколоты углы
        P,c=box(at,size,rot,bev); r=min(size)/2
        for _ in range(cuts): n=unit(rd.normal(size=3)); P.append((n,n@c+max(abs(turn(n,*[-v for v in rot]))*A(size)/2)*rd.uniform(.98,1.1)))
        solid(P,c,lit,MOSS,.13 if glow else .035,.1,b,g if glow else Mesh())
    put((0,1.6,.3),(4.2,3.8,3.8),(0,6,2),.5,9,True); put((.1,4.6,.3),(3.5,2.5,3.1),(0,-5,-2),.45,7,True); put((0,7.2,.6),(5.1,3.7,2.8),(0,0,0),.5,9); put((0,7.1,-1.),(4.7,3.,2.),(0,0,0),.2,0)
    for i,x in enumerate((-1.86,-.62,.62,1.86)):
        y=(0,.25,.18,-.15)[i]; put((x,8.8+y,-.95),(1.24,1.45,3.),(8+3*rd.uniform(-1,1),3*rd.uniform(-1,1),2*rd.uniform(-1,1))); put((x,7.4+y,-2.4),(1.24,2.45,1.3),(3*rd.uniform(-1,1),0,2*rd.uniform(-1,1))); put((x,6.1+y*.5,-1.7),(1.14,1.05,1.7))
        P,c=spike(1.5,.42,(-.3,1,0),(x,9.3+y,.2),5,.2); solid(P,c,MOSS,MOSS,.05,.06,b,g)
    put((2.45,5.9,-1.),(1.6,2.5,2.2),(0,0,16),.35); put((.8,5.3,-2.55),(3.1,1.3,1.4),(0,6,-8),.3)
    return b,g
def icicle():     # огромная сосулька остриём вниз, ноль у острия
    b,g=two()
    for h,w,a,l in ((10.,1.3,(0,0,0),(0,0,0)),(6.8,.8,(1.1,3.4,.3),(0,0,8)),(6.,.8,(-1.1,4.2,-.2),(0,0,-7)),(4.6,.6,(.2,5.4,1.),(-9,0,0))): P,c=spike(h,w,(180+l[0],l[1],l[2]),(a[0],a[1]+h,a[2]),6,.25); solid(P,c,ICE,ICE,.08,.07,b,g)
    return b,g
def moon():       # полная луна радиусом 5: кратеры темнее, край светится
    g=Mesh(); P=S.dots(330,1.6,480); P/=np.linalg.norm(P,axis=1)[:,None]; cr=[(unit(rd.normal(size=3)),rd.uniform(.16,.42)) for _ in range(26)]; n1=S.noise(4,2.)
    for t in ConvexHull(P).simplices:
        a,b,c=P[t]; t=t if np.cross(b-a,c-a)@(a+b+c)>0 else t[::-1]; d=unit(P[t].mean(0)); k=.16+.05*n1(d)
        for q,w in cr: x=np.arccos(np.clip(d@q,-1,1))/w; k+=.2*(x<.82)-.1*(.82<=x<1.05)
        g.tri(*(P[t]*5),ICE(np.clip(k,.02,.6))*rd.uniform(.94,1.04))
    return None,g
def snowflake():  # снежинка-пила в плоскости YZ, шесть прямых лучей с парными иглами
    b,g=two()
    for i in range(6):
        R=(i*60,0,0); P,c=spike(5.4,.42,(0,0,0),(0,.3,0),6,.75); solid([(turn(n,*R),d) for n,d in P],turn(A(c,float),*R),ICE,ICE,.05,.05,b,g)
        for y,h in ((1.7,1.9),(3.1,1.3)):
            for s in (1,-1): P,c=spike(h,.24,(58*s,0,0),(0,y,0),5,.7); solid([(turn(n,*R),d) for n,d in P],turn(A(c,float),*R),ICE,ICE,.035,.035,b,g)
    lathe(g,[(-.55,.0),(-.4,1.1),(.4,1.1),(.55,.0)],6,lambda i,j: ICE(.05),rot=(0,0,90)); return b,g
def tentacle(): b,g=two(); p,r=curl(24,9.,5.6,.7,.95); limb(p,r,SEA,ICE,8,2,b,g,suck=True); return b,g
# ---- свет ----
def gate():       # врата вечности: два пилона и перекладина с солнцем, между ними сияние. Лицом к -Z
    b,g=two()
    for s in (1,-1):
        for i in range(5): w=2.2-.16*i; solid(*box((3.1*s,-3.8+1.7*i,0),(w,1.6,w*.9),bev=.14),GOLD,GOLD,.07,.07,b,g)
        g.both(A([[2.6*s,-4,-1.1],[3.6*s,-4,-1.1],[3.4*s,3.2,-.95],[2.8*s,3.2,-.95]]),GOLD(.1))
    solid(*box((0,4.5,0),(9.4,1.3,2.3),bev=.2),GOLD,GOLD,.09,.09,b,g); solid(*box((0,5.6,0),(10.2,.7,2.7),bev=.2),GOLD,GOLD,.08,.08,b,g)
    lathe(b,[(-.4,1.5),(-.2,1.75),(.3,1.75),(.45,1.45)],14,lambda i,j: GOLD(rd.uniform(.3,.6)),at=(0,6.7,0),rot=(-90,0,0)); lathe(g,[(-.55,.0),(-.35,1.35),(.35,1.35),(.55,.0)],14,lambda i,j: GOLD(.02),at=(0,6.7,0),rot=(-90,0,0))
    for s in (1,-1):
        for k in range(5): q=A([[1.5*s,6.9-.25*k,0],[(5.6-.5*k)*s,7.9-.62*k,0],[(5.2-.5*k)*s,7.3-.62*k,.05],[1.5*s,6.6-.25*k,0]]); b.both(q,GOLD(.28+.08*k))
    n=9
    for i in range(n):
        for j in range(n): p=lambda i,j: A([-2.1+4.2*i/n,-4.6+8.6*j/n,.12*sin(i*2.1+j*1.7)]); k=.02+.42*((i-4)**2+(j-5)**2)**.5/6; g.both(A([p(i,j),p(i+1,j),p(i+1,j+1),p(i,j+1)]),GOLD(k)*rd.uniform(.92,1.08))
    return b,g
def sun():        # солнце радиусом 5 с короной языков, ноль внизу
    g=Mesh(); P=S.dots(240,1.6,400); P/=np.linalg.norm(P,axis=1)[:,None]; n1=S.noise(9,2.2)
    for t in ConvexHull(P).simplices: a,b,c=P[t]; t=t if np.cross(b-a,c-a)@(a+b+c)>0 else t[::-1]; d=unit(P[t].mean(0)); g.tri(*(P[t]*3.4+[0,5,0]),GOLD(np.clip(.14+.16*n1(d),.0,.5))*rd.uniform(.95,1.05))
    for i in range(64): d=P[int((i+.5)*len(P)/64)]; u=unit(np.cross(d,[.3,1,.2])); w=np.cross(d,u); r=rd.uniform(.3,.55); L=rd.uniform(1.,2.6); q=[d*3.25+(u*cos(a)+w*sin(a))*r for a in (0,2.1,4.2)]; t=d*(3.3+L)+u*rd.uniform(-.6,.6); [g.both(A([q[k],q[(k+1)%3],t])+[0,5,0],A([GOLD(.25),GOLD(.25),GOLD(.62)])) for k in range(3)]
    return None,g
def sundisk():    # солнечный диск сфинкса: золотой обод, лучи, раскалённая середина, лицом к -Z
    b,g=two(); R=(-90,0,0); lathe(b,[(-.5,3.1),(-.5,3.9),(.35,4.1),(.6,3.5),(.45,3.)],24,lambda i,j: GOLD(rd.uniform(.28,.6)),rot=R); lathe(g,[(-.3,2.95),(.35,2.95),(.9,1.6),(1.1,.0)],16,lambda i,j: GOLD([.35,.16,.03][i]),rot=R); lathe(b,[(-.6,.0),(-.4,3.05)],24,lambda i,j: GOLD(.6),rot=R)
    for i in range(16):
        P,c=spike(2.6 if i%2 else 1.7,.42,(0,0,0),(0,4.,0),5,.3); T=lambda v: turn(v,0,0,i*22.5); solid([(T(n),d) for n,d in P],T(A(c,float)),GOLD,GOLD,.05,.05,b,g)
    return b,g
# ---- тень ----
def crown():      # корона: широкий обруч с зубцами, ноль внизу. Внутрь помещается враг
    b,g=two(); n=12
    for i in range(n):
        a=(i+.5)*360/n; h=(6.6,3.2)[i%2]; T=lambda v: turn(v,0,a,0); P,c=box((0,1.3,-4.6),(2.6,2.6,.7),bev=.14); solid([(T(m),d) for m,d in P],T(A(c,float)),IRON,VOID,.06,.07,b,g)
        P,c=spike(h,.62,(8,0,0),(0,2.4,-4.6),5,.35); solid([(T(m),d) for m,d in P],T(A(c,float)),IRON,VOID,.06,.05,b,g)
        if i%2==0: q=T(A([[0,.4,-5.1],[.55,1.3,-5.2],[0,2.2,-5.1],[-.55,1.3,-5.2]])); g.both(q,VOID(.05))
    return b,g
def thorn(): b,g=two(); p,r=curl(20,8.6,4.6,1.1,.6); limb(p,r,VOID,VOID,6,1,b,g); return b,g
ALL=dict(Arrow=arrow,Lamp=lamp,Leaf=leaf,Island=island,Petal=petal,Peak=peak,Cart=cart,Wall=wall,Root=root,Volcano=volcano,Twister=twister,Icicle=icicle,Fist=fist,Moon=moon,Snowflake=snowflake,Tentacle=tentacle,Gate=gate,Sun=sun,SunDisk=sundisk,Crown=crown,Thorn=thorn)
if __name__=='__main__':
    for k in sys.argv[2:] or ALL: r=np.random.default_rng(sum(map(ord,k))); globals()['rd']=F.rd=S.rd=r; F.write(sys.argv[1],{k:ALL[k]},'sign_meshes.py')
