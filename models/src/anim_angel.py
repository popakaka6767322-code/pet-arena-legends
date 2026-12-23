# Скелет и движения крылатого стража: парит на белых крыльях, рубит мечом света
from rigkit import *
from anim_phoenix import blend
from angel import SH,EL,WR,LG,SW,ARM,FE,HC
B={'Hips':(None,(0,.05,2.7),(0,.05,3.05)),'Spine':('Hips',(0,.05,3.05),(0,.02,3.55)),'Chest':('Spine',(0,.02,3.55),(0,0,4.5)),'Neck':('Chest',(0,.0,4.55),(0,-.06,4.95)),'Head':('Neck',(0,-.06,4.95),(0,-.1,5.8)),'SkirtF':('Hips',(0,-.38,2.95),(0,-.75,1.1)),'SkirtB':('Hips',(0,.42,2.95),(0,.95,1.1))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.15,.0,4.35),(.8,.05,4.4)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(1.38,-.55,2.3)),('Leg','Hips',LG[0],LG[1]),('Shin','Leg',LG[1],LG[2]),('Foot','Shin',LG[2],(.46,-.5,.12)),('Wing','Chest',tuple(ARM[0]),tuple(ARM[1])),('Fan','Wing',tuple(ARM[1]),tuple(ARM[2])),('Tip','Fan',tuple(ARM[2]),(4.4,.9,8.2))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin','Wing','Fan') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
B['Sword']=('HandR',tuple(SW),tuple(SW+A(0,0,1)))
BONES,SMOOTH,FPS=B,3,30
RAD=dict(Hips=.42,Spine=.42,Chest=.62,Neck=.28,Head=.5,Clav=.4,Arm=.3,Fore=.24,Hand=.22,Leg=.34,Shin=.24,Foot=.2)
def wg(a,b,c,sw=0): return {n+q:(0,x*v,-x*z) for q,x in (('L',1),('R',-1)) for n,v,z in (('Wing',a,sw),('Fan',b,sw*.4),('Tip',c,sw*.3))}   # плюс опускает крыло, sw отводит назад
def flap(p,top=-12,low=46,fold=16):
    c=cos(2*np.pi*p); d=max(0,sin(2*np.pi*(p-.03))); u=max(0,-sin(2*np.pi*(p-.03))); d2=max(0,sin(2*np.pi*(p-.1))); u2=max(0,-sin(2*np.pi*(p-.1))); return wg((top+low)/2+(top-low)/2*c,-9*d+fold*u,-12*d2+fold*1.1*u2,12*u-6*d)
class An(Bip):
    def extra(s,kind,t,h):
        tr,hd,back,w=s.trail(kind,t,h); f=st(0,.35,t) if kind=='faint' else 0; k=lambda T,*v: key(t,T,v); a6=(0,.32,.46,.56,.72,1); c5=(0,.32,.46,.74,1); b4=(0,.3,.72,1); T7=(0,.2,.42,.52,.58,.76,1)
        d={'idle':6+1.5*S_(t),'walk':20,'run':70,'attack':k(a6,6,-56,20,100,106,6),'cast':k(c5,6,-14,48,44,6),'buff':k(b4,6,-4,-4,6),'ult':k(T7,6,50,-66,44,98,94,6),'faint':6+78*st(.2,.6,t)}.get(kind,6)
        W={'idle':lambda: flap(3*t),'walk':lambda: flap(t,-14,48),'run':lambda: flap(t,-16,54,22),'hit':lambda: blend(flap(0),wg(-22,-14,-14,24),sin(np.pi*t)),'attack':lambda: wg(k(a6,-12,-28,16,48,34,-12),k(a6,0,-10,18,-4,0,0),k(a6,0,-14,22,-8,0,0),k(a6,0,14,36,14,0,0)),
         'cast':lambda: wg(k(c5,-12,-26,36,30,-12),k(c5,0,-10,-8,-6,0),k(c5,0,-14,-12,-8,0),k(c5,0,22,-28,-24,0)),'buff':lambda: wg(k(b4,-12,-24,-24,-12)+4*S_(t*8)*st(.25,.35,t)*st(.85,.7,t),k(b4,0,-12,-12,0),k(b4,0,-16,-16,0),k(b4,0,-12,-12,0)),
         'ult':lambda: wg(k(T7,-12,40,-28,10,52,40,-12),k(T7,0,26,-14,20,-6,0,0),k(T7,0,32,-18,22,-10,0,0),k(T7,0,10,0,36,10,0,0)),'faint':lambda: wg(*(key(t,(0,.2,.42,.6,.8,1),q) for q in ((-12,-26,-14,22,30,30),(0,-12,-14,14,20,20),(0,-14,-18,10,14,14),(0,10,16,30,34,34))))}[kind]()
        W.update(Sword=s.held(h,'R',d),SkirtF=(-.5*tr+{'run':10,'walk':4}.get(kind,0)+w(0)-14*f,0,0),SkirtB=(-.5*tr+{'run':16,'walk':6}.get(kind,0)+w(.1)-18*f,0,0)); return W
Q=An(B,[(-.82,-.55),(.24,-.55)],RAD,pose=dict(Hips=4,Spine=0,Chest=0,Neck=0,Head=-4),al=(8,16,22,0,0),ar=(16,14,34,0,0),T=1.1,RT=.8,lean=14,fly=1.2,lie=.6,fist=.2,tip=.2,hop=1.3,at=(1.15,1.2,1.3,1.8))
solve=Q.base; weights=Q.weights
def fix(V,W,names):
    p=sym(V); k=st(4.82,5.0,V[:,2])[:,None]*(p[:,:1]<.8); W=W*(1-k)+one(names,'Head')*k; return W/W.sum(1,keepdims=True)
def bind(o,v,near,inv,names):
    n=len(v); x,y,z=v.T; O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1)); s=(x>0)[:,None]; L=lambda q: np.where(s,O(q+'L'),O(q+'R'))
    if o in('Hilt','Blade'): return T_('Sword')
    if o=='Halo': return T_('Head')
    if o=='Eyes': return np.where((z>4.8)[:,None],O('Head'),O('Chest'))
    if o=='Tabard': a=st(2.85,2.3,z)[:,None]; b=(y>0)[:,None]; return O('Hips')*(1-a)+a*np.where(b,O('SkirtB'),O('SkirtF'))
    if o=='Armor':
        def f(q,i):
            c=q.mean(0); q_='L' if c[0]>0 else 'R'
            return O('Fore'+q_) if c[2]<3.4 and abs(c[0])>.95 else O('Clav'+q_)*.6+O('Arm'+q_)*.4 if abs(c[0])>.8 else near(q)
        W=np.zeros((n,len(names)))
        for i in range(inv.max()+1): m=inv==i; W[m]=f(v[m],m)
        return W
    if o[:4]=='Wing':
        q_='L' if v[:,0].mean()>0 else 'R'; q=v*A(1 if q_=='L' else -1,1,1); D=np.stack([blade(q,*it) for it in FE]); r=np.stack([it[0] for it in FE])[D.argmin(0)]; e=np.array([min(((np.linalg.norm(c-(ARM[j]+(ARM[j+1]-ARM[j])*k)),j+k) for j in (0,1) for k in np.linspace(0,1,11)))[1] for c in r])
        w=np.zeros((n,len(names))); b=st(.8,1.2,e); c=st(1.7,2.0,e); w[:,names.index('Wing'+q_)]=1-b; w[:,names.index('Fan'+q_)]=b*(1-c); w[:,names.index('Tip'+q_)]=b*c; return w
    return near(v)
ANIMS=Q.anims(2.8); SPEED=Q.SPEED; CAM=(4.6,36)
