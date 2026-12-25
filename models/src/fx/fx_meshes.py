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
    RUN=[[(0,-1,0,1),(0,1,.6,.4),(0,.2,.6,-.4)],[(-.5,-1,-.5,1),(.5,-1,.5,1),(-.5,.4,.5,-.3)],[(0,-1,0,1),(0,1,.6,.4),(0,1,-.6,.4)],[(0,-.5,.5,0),(.5,0,0,.6),(0,.6,-.5,0),(-.5,0,0,-.5),(0,-.5,.5,-1)],[(-.5,-1,-.5,1),(-.5,1,.5,.3),(.5,.3,-.5,-.2),(-.5,-.2,.5,-1)],[(.4,1,-.4,.2),(-.4,.2,.4,-.2),(.4,-.2,-.4,-1)]]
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
lua=lambda x: '{ '+', '.join(f'{v:.3f}' for v in x)+' }'
def info(name,m,glow):
    V=A(m.t,float).reshape(-1,3); C=np.repeat(np.clip(A(m.c),0,1.1)/1.1*255,3).round().astype('u1'); K,ix=np.unique(np.c_[V.round(4),C],axis=0,return_inverse=True); ix=ix.ravel(); V,C=K[:,:3],K[:,3].astype('u1'); lo,hi=V.min(0),V.max(0); c=(lo+hi)/2; n=len(V); assert n<65535 and np.abs(V-c).max()<16
    ids=np.zeros((n,4),'u1'); w=ids.copy(); w[:,0]=255; raw=((V-c)*2000).round().astype('<i2').tobytes()+np.repeat(C[:,None],3,1).tobytes()+ids.tobytes()+w.tobytes()+ix.astype('<u2').tobytes(); raw+=b'\0'*(-len(raw)%3)
    return f'{{ name = "{name}", glow = {str(glow).lower()}, color = "FFFFFF", center = {lua(c)}, size = {lua(np.maximum(hi-lo,.02))}, verts = {n}, tris = {len(m.t)}, flat = 0, data = "{base64.b64encode(raw).decode()}" }}',len(m.t),(hi-lo),(lo,hi)
def write(root):
    for name,f in dict(Rock=rock,Spire=spire,Plate=plate,Blade=blade,Ring=ring,Seal=seal,Crack=crack,Swirl=swirl,Star=star,Bolt=bolt,Ray=ray).items():
        b,g=f(); M=[info('Body',b,False)] if b else []; M.append(info('Glow',g,True)); lo=np.min([m[3][0] for m in M],0); hi=np.max([m[3][1] for m in M],0); c=(lo+hi)/2; s=hi-lo
        t='\n'.join(['-- Собрано models/src/fx/fx_meshes.py, руками не менять.','return {',f'\theight = {hi[1]:.2f},','\tbones = { { "Root", 0, 0, 0, 0 } },','\tmoving = {},','\tmeshes = {',*[f'\t\t{m[0]},' for m in M],'\t},',f'\tshapes = {{ {{ 0, true, true, "FFFFFF", {c[0]:.3f}, {c[1]:.3f}, {c[2]:.3f}, 0, 0, 0, 1, {max(s[0],.05):.3f}, {max(s[1],.05):.3f}, {max(s[2],.05):.3f} }} }},','}','']); open(f'{root}/Props/Fx{name}.luau','w').write(t); print('Fx'+name,'треуг.',[m[1] for m in M],'размер',s.round(2),'КБ',len(t)//1000)
if __name__=='__main__': write(sys.argv[1])
