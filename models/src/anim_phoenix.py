# Скелет и движения феникса: висит в воздухе на взмахах, ленты хвоста вьются следом, бьёт с пикирования
from rigkit import *
from phoenix import ARM,FE,LG,HC,RS
B={'Hips':(None,(0,.2,2.75),(0,.1,3.2)),'Spine':('Hips',(0,.1,3.2),(0,.0,3.7)),'Chest':('Spine',(0,0,3.7),(0,-.1,4.4)),'Neck':('Chest',(0,-.1,4.4),(0,-.65,5.15)),'Head':('Neck',(0,-.65,5.15),(0,-1.6,5.45)),
 'Tail1':('Hips',(0,.3,2.6),(0,.8,1.75)),'Tail2':('Tail1',(0,.8,1.75),(0,1.1,.6)),'Tail3':('Tail2',(0,1.1,.6),(0,1.2,-.6)),'Tail4':('Tail3',(0,1.2,-.6),(0,1.6,-2.2))}
for q,x in (('L',1),('R',-1)):
    a=[(c[0]*x,c[1],c[2]) for c in ARM]; B['Arm'+q]=('Chest',a[0],a[1]); B['Fore'+q]=('Arm'+q,a[1],a[2]); B['Hand'+q]=('Fore'+q,a[2],(4.6*x,.2,6.3)); m=lambda v: (v[0]*x,v[1],v[2]); B['Leg'+q]=('Hips',m(LG[0]),m(LG[1])); B['Shin'+q]=('Leg'+q,m(LG[1]),m(LG[2])); B['Foot'+q]=('Shin'+q,m(LG[2]),(.34*x,-.35,1.55))
BONES,SMOOTH,FPS=B,4,30
RAD=dict(Hips=.5,Spine=.6,Chest=.62,Neck=.36,Head=.36,Arm=.2,Leg=.24,Shin=.12,Foot=.12)
def wg(a,b,c,sw=0): return {n+q:(0,x*v,-x*z) for q,x in (('L',1),('R',-1)) for n,v,z in (('Arm',a,sw),('Fore',b,sw*.5),('Hand',c,sw*.3))}   # плюс опускает крыло, sw отводит назад
def flap(p,top=-28,low=52,fold=20):
    c=cos(2*np.pi*p); d=max(0,sin(2*np.pi*(p-.03))); u=max(0,-sin(2*np.pi*(p-.03))); d2=max(0,sin(2*np.pi*(p-.1))); u2=max(0,-sin(2*np.pi*(p-.1))); return wg((top+low)/2+(top-low)/2*c,-10*d+fold*u,-14*d2+fold*1.1*u2,12*u-6*d)
def blend(P,Q_,e): return {n:tuple(A(*P[n])*(1-e)+A(*Q_[n])*e) for n in P}
class Ph(Bip):
    def extra(s,kind,t,h):
        tr,hd,back,w=s.trail(kind,t,h); k=lambda T,*v: key(t,T,v); T7=(0,.2,.42,.52,.58,.76,1); a6=(0,.3,.46,.56,.72,1); c5=(0,.32,.46,.74,1)
        W={'idle':lambda: flap(3*t),'walk':lambda: flap(t,-30,56),'run':lambda: flap(t,-32,62,28),'hit':lambda: blend(flap(0),wg(-34,-20,-20,24),sin(np.pi*t)),
         'attack':lambda: wg(k(a6,-28,-52,10,58,40,-28),k(a6,0,-14,24,-4,0,0),k(a6,0,-18,26,-8,0,0),k(a6,0,8,44,16,0,0)),'cast':lambda: wg(k(c5,-28,-50,46,40,-28),k(c5,0,-14,-10,-8,0),k(c5,0,-18,-14,-10,0),k(c5,0,26,-44,-38,0)),
         'buff':lambda: wg(k((0,.3,.72,1),-28,-44,-44,-28)+4*S_(t*8)*st(.25,.35,t)*st(.85,.7,t),k((0,.3,.72,1),0,-14,-14,0),k((0,.3,.72,1),0,-18,-18,0),k((0,.3,.72,1),0,-14,-14,0)),
         'ult':lambda: wg(k(T7,-28,40,-54,10,60,50,-28),k(T7,0,30,-16,22,-6,0,0),k(T7,0,36,-20,24,-10,0,0),k(T7,0,10,0,44,10,0,0)),'faint':lambda: wg(*(key(t,(0,.2,.42,.6,.8,1),q) for q in ((-28,-44,-30,16,24,24),(0,-14,-20,8,8,8),(0,-18,-24,6,6,6),(0,10,16,4,4,4))))}[kind]()
        f=st(.35,.62,t) if kind=='faint' else 0; b={'idle':1,'walk':1,'run':2}.get(kind,2); v=lambda p: S_(t,b,-p)*{'idle':5,'walk':7,'run':8}.get(kind,7)
        g=-.55*tr+{'walk':14,'run':30}.get(kind,0)*(1-f); W.update(Tail1=(g+.4*back+v(.05)*.6+26*f,0,.6*v(.0)),Tail2=(.25*back+v(.2)+12*f,0,v(.15)),Tail3=(.1*back+1.2*v(.35)+8*f,0,1.3*v(.3)),Tail4=(1.4*v(.5)-6*f,0,1.5*v(.45))); return W
    def attack(s,t):   # взмыл и ударил с пике клювом и когтями
        k=lambda *v: key(t,(0,.3,.46,.56,.72,1),v); e=s.u; ft=lambda a: (k(0,.1,-1.5,-1.9,-.9,0)*a,0,k(0,0,-50,-40,-10,0)); L=lambda q,a: (s.o['fly']*0+ft(a)[0],0,0)
        r=s.pose('attack',t,dict(Hips=k(0,-20,42,34,14,0),Spine=k(0,-6,6,4,2,0),Chest=k(0,-8,4,6,4,0),Neck=k(0,10,-10,14,6,0),Head=k(0,12,-28,-32,-14,0)),mv=(0,k(0,1.0,-1.6,-2.1,-1.3,0),k(0,1.0,-.9,-1.2,-.3,0))); return r
Q=Ph(B,[(-.5,-.42),(.25,-.42)],RAD,pose=dict(Hips=0,Spine=0,Chest=0,Neck=0,Head=0),fly=2.55,tailz=.2,u=1.1,T=.95,RT=.5,lean=20,lie=.62,hop=1.5,at=(1.2,1.2,1.3,1.7),jaw=0,fist=.1,tip=.1)
solve=Q.base
def weights(V,names,H,T): return Q.weights(V,names,H,T)
def fix(V,W,names):   # кость крыла в теле держится за плечо
    p=sym(V); a=st(.45,.8,p[:,0])[:,None]*(V[:,2:]>3.9); L=(V[:,0]>0)[:,None]; g=lambda n: np.where(L,one(names,n+'L'),one(names,n+'R')); b=st(1.2,1.5,p[:,0])[:,None]; return W*(1-a)+a*(g('Arm')*(1-b)+g('Fore')*b)
def bind(o,v,near,inv,names):
    n=len(v); O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1))
    if o=='Eyes': return T_('Head')
    if o=='Beak': return islands(v,inv,lambda q,i: O('Head') if q[:,2].mean()>4 else O(('Foot')+('L' if q[:,0].mean()>0 else 'R')))
    if o in('Tail','Gems'):
        z=v[:,2]; e=np.interp(z,[-2.3,-.6,.6,1.75,2.6],[3.4,2.5,1.5,.5,-.2]); W=np.zeros((n,len(names)))
        for i in range(4): W[:,names.index(f'Tail{i+1}')]=np.clip(1.15-abs(e-i-.0),0,1)**2+1e-9
        return W/W.sum(1,keepdims=True)
    if o=='Plume': 
        def f(q,i): c=q.mean(0); return None
        W=near(v); k=(v[:,2]>5.4); W[k]=O('Head'); m=(v[:,2]<2.9); a=st(2.8,1.9,v[:,2])[:,None]; W=np.where(m[:,None],O('Hips')*(1-a)+O('Tail1')*a,W); c=(v[:,2]>2.9)&(v[:,2]<=5.4); b=st(4.3,4.8,v[:,2])[:,None]; return np.where(c[:,None],O('Chest')*(1-b)+O('Neck')*b,W)
    if o[:4]=='Wing':   # перо целиком держится за своё место на крыле
        s='L' if v[:,0].mean()>0 else 'R'; q=v*A(1 if s=='L' else -1,1,1); D=np.stack([blade(q,*it) for it in FE]); r=np.stack([it[0] for it in FE])[D.argmin(0)]; e=np.array([min(((np.linalg.norm(x-(ARM[j]+(ARM[j+1]-ARM[j])*k)),j+k) for j in (0,1) for k in np.linspace(0,1,11)))[1] for x in r])
        w=np.zeros((n,len(names))); b=st(.8,1.2,e); c=st(1.7,2.0,e); w[:,names.index('Arm'+s)]=1-b; w[:,names.index('Fore'+s)]=b*(1-c); w[:,names.index('Hand'+s)]=b*c; return w
    return near(v)
ANIMS=Q.anims(2.7); SPEED=Q.SPEED; CAM=(4.8,34)
