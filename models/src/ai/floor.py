# floor.py Локация ...: каменный пол арены из картинки сверху -> hq/xp_Floor<Локация>2_low.blend и xp_Seal<Локация>2_low.blend с картинками.
# Floor: четверть кольца, в игре ставится четыре раза с поворотом. Seal: круг с гербом посередине, целиком.
import sys,os; from aikit import *; import bpy; from PIL import Image; from scipy.ndimage import map_coordinates,gaussian_filter,grey_closing
R,CUT,Z=26.,.36,1024   # радиус в стадах; где кончается герб; сторона картинки
#            лист, центр x y, радиус в точках; с какой четверти брать; свечение: оттенок от, до, насыщенность, яркость; золото
SRC=dict(GreenHills=('floor_4',1050,1055.5,925,1,(125,165,.42,.55),1),OldForest=('floor_4',2048+995,1055.5,925,0,(165,195,.5,.6),0),Ruins=('floor_4',1050.5,2048+994.5,925,2,(28,56,.55,.84),0),FireMountains=('floor_4',2048+996,2048+994.5,925,1,(5,48,.72,.72),0),SkyLimit=('floor_SkyLimit',1023.5,1026.5,950,0,(192,222,.42,.78),1))
PROF=[(0,.08),(.285,.08),(.3,0),(CUT,0),(.55,0),(.565,.1),(.615,.1),(.635,-.05),(.655,0),(.735,0),(.75,.15),(.785,.15),(.8,.0)]      # радиус, высота
rim=[(.83,.05),(.845,.5),(.955,.5),(.975,.38),(.975,-1)]; key=[(.812,.05),(.825,.78),(.985,.78),(1.,.64),(1.,-1)]      # край: обычный камень и восемь больших
def tile(name):
    f,cx,cy,rp,q0,gl,gold=SRC[name]; I=np.asarray(Image.open(f'img/{f}.png').convert('RGB'),float)/255
    at=lambda r,t: np.stack([map_coordinates(I[...,k],[cy-r*rp*np.sin(t),cx+r*rp*np.cos(t)],order=1,mode='nearest') for k in range(3)],-1)
    G=[radians(x) for x in ((78.4,69.6,61.8,54.6,35.4,27.5,19.8,11.6))]; SW=((0,3),(1,5),(4,2),(6,3),(7,2)) if name in ('GreenHills','FireMountains') else ((0,6),(1,5))      # руны, похожие на настоящие спорные знаки, закрыты другими с того же пояса
    def band(r,a,b):
        c=at(r,b+a)
        for d,s_ in SW: w=(st(radians(4.1),radians(3.3),np.abs(a-G[d]))*st(.648,.658,r)*st(.742,.732,r))[...,None]; c=c*(1-w)+at(r,b+a-G[d]+G[s_])*w
        return c
    def ring(r,t):      # четверть повторяется по кругу, у шва первые градусы плавно перетекают из соседней
        a=np.mod(t,pi/2); w=st(0,.16,a)[...,None]; b=q0*pi/2; r=np.minimum(r,.972+.024*st(.125,.1,np.minimum(a,np.minimum(pi/2-a,np.abs(a-pi/4))))); return band(r,a,b)*w+at(r,b+pi/2+a)*(1-w)
    def seal(r,t): w=st(.31,CUT-.01,r)[...,None]; return at(r,t)*(1-w)+ring(r,t)*w
    return ring,seal,gl,gold
def maps(c,gl,gold,n,k):    # цвет, рельеф, свечение, шероховатость, металл; k: точек картинки на стад
    h,s,v=[x.reshape(Z,Z) for x in hsv(c.reshape(-1,3))]; g=st(gl[0]-8,gl[0],h)*st(gl[1]+8,gl[1],h)*st(gl[2]-.1,gl[2]+.08,s)*st(gl[3]-.12,gl[3]+.05,v); g=np.maximum(g,grey_closing(g,size=(45,45))*st(.7,.9,v)*st(.2,.35,s)); g=gaussian_filter(g,.7)
    au=st(30,36,h)*st(56,50,h)*st(.34,.5,s)*(1-g)*gold; y=c@A(.299,.587,.114); y=y*(1-g)+.05*g; H=gaussian_filter(y,1.2)*.35+gaussian_filter(y,3)*.4
    gx,gy=np.gradient(H,axis=1),np.gradient(H,axis=0); m=np.stack([-gx*9,gy*9,np.ones_like(gx)],-1); m/=np.linalg.norm(m,axis=-1,keepdims=True)
    c=np.clip(c.mean(-1,keepdims=True)*(-.06)+c*1.06,0,1); s8=lambda x: Image.fromarray((np.clip(x,0,1)*255).round().astype('u1'))
    T='../hq/tex/xp_'+n+'2_'; s8(c).save(T+'color.png'); s8(m*.5+.5).save(T+'normal.png'); s8(g*.7).save(T+'glow.png'); s8(.78-.4*au-.2*g).save(T+'rough.png'); s8(au*.8).save(T+'metal.png'); s8(np.ones_like(g)).save(T+'ao.png'); print(n,'свечение',(g>.5).mean().round(3),'золото',(au>.5).mean().round(3))
def save(n,V,F,U):
    bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new('Body'); me.from_pydata(V.tolist(),[],F.tolist()); me.uv_layers.new(name='UVMap'); me.uv_layers[0].data.foreach_set('uv',U[F.ravel()].ravel() if len(U)==len(V) else U.ravel()); me.polygons.foreach_set('use_smooth',np.ones(len(F),bool)); o=bpy.data.objects.new('Body',me); bpy.context.scene.collection.objects.link(o); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(f'../hq/xp_{n}2_low.blend')); print(n,'треугольников',len(F))
def grid(P,close):     # P: строки по радиусу, столбцы по углу
    a,b=P.shape[:2]; i=np.arange(a*b).reshape(a,b); q=[(i[:-1,:-1],i[1:,:-1],i[1:,1:]),(i[:-1,:-1],i[1:,1:],i[:-1,1:])]; return np.concatenate([np.stack(t,-1).reshape(-1,3) for t in q])
inset=lambda u: (u*(Z-2)+1)/Z
for name in sys.argv[1:]:
    ring,seal,gl,gold=tile(name); e=(np.arange(Z)+.5)/Z; e=(e*Z-1)/(Z-2); x,y=np.meshgrid(e,e[::-1]); maps(ring(np.hypot(x,y),np.arctan2(y,x)),gl,gold,'Floor'+name,Z/R)
    x,y=(2*x-1)*CUT,(2*y-1)*CUT; maps(seal(np.hypot(x,y),np.arctan2(y,x)),gl,gold,'Seal'+name,Z/(2*CUT*R))
    # кольцо: четверть от 0 до 90 градусов
    K,B=radians(5.9),radians(6.7); th=np.unique(np.round(np.concatenate([[0,K,B],np.linspace(B,pi/4-B,6),[pi/4-K,pi/4,pi/4+K],np.linspace(pi/4+B,pi/2-B,6),[pi/2-K,pi/2]]),6))
    near=np.minimum(th,np.minimum(pi/2-th,np.abs(th-pi/4)))<=K+1e-4; p0=A(*PROF)[3:]; r=np.concatenate([p0[:,0],np.zeros(5)]); rows=[]
    for t,big in zip(th,near): q=np.concatenate([p0,A(*(key if big else rim))]); rows.append(np.c_[q[:,0]*np.cos(t),q[:,0]*np.sin(t),q[:,1]/R])
    P=np.stack(rows,1); V=P.reshape(-1,3)*R; w=P[...,:2].copy(); w[-1]*=(.90/np.hypot(w[-1][:,0],w[-1][:,1]))[:,None]      # стенке достаётся кусок того же камня
    F=grid(P,False); U=inset(np.clip(w.reshape(-1,2),0,1)); save('Floor'+name,V,F,U)
    # герб
    th=np.linspace(0,2*pi,49); q=A(*PROF)[1:4]; P=np.stack([np.c_[q[:,0]*cos(t),q[:,0]*sin(t),q[:,1]/R] for t in th],1); V=np.r_[P.reshape(-1,3),[[0,0,.08/R]]]*R; F=np.r_[grid(P,False),[(len(V)-1,i,i+1) for i in range(48)]]; U=inset(V[:,:2]/R/CUT/2+.5); save('Seal'+name,V,F,U)
