# Скелет и движения сфинкса: величавый львиный шаг, крылья приоткрыты, бьёт лапой
from rigkit import *
from sphinx import F_,B_,TL,WR_,WM
T_=[q[:3] for q in TL]
B={'Hips':(None,(0,1.6,2.65),(0,.7,2.7)),'Spine':('Hips',(0,.7,2.7),(0,-.3,2.85)),'Chest':('Spine',(0,-.3,2.85),(0,-1.1,3.2)),'Neck':('Chest',(0,-1.1,3.2),(0,-1.6,4.4)),'Head':('Neck',(0,-1.58,4.45),(0,-1.75,5.6))}
for i in range(4): B[f'Tail{i+1}']=('Hips' if i==0 else f'Tail{i}',T_[i],T_[i+1])
for q,x in (('L',1),('R',-1)): B['Wing'+q]=('Chest',(WR_[0]*x,*WR_[1:]),(WM[0]*x,*WM[1:])); B['Fan'+q]=('Wing'+q,(WM[0]*x,*WM[1:]),(1.6*x,1.4,6.4))
class Sp(Quad):
    def extra(s,kind,t):
        b=S_(t); w=S_(t*8)*st(.25,.4,t)*st(1,.8,t); T7=(0,.2,.44,.54,.6,.74,1)
        u,f,u2={'idle':(3*b,2*b,2*b),'walk':(4*S_(t,2),4,3*S_(t,2,-.1)),'run':(10+12*S_(t,1,.1),14,10*S_(t)),'attack':(key(t,(0,.3,.46,.56,.7,1),(0,-26,6,14,8,0)),key(t,(0,.3,.46,.56,.7,1),(0,-10,16,20,12,0)),0),'hit':(-20*sin(np.pi*t),0,0),'cast':(key(t,(0,.3,.44,.72,1),(0,14,-46,-40,0)),key(t,(0,.3,.44,.72,1),(0,10,-24,-20,0)),0),
          'buff':(key(t,(0,.28,.66,1),(0,-52,-52,0))+5*w,key(t,(0,.28,.66,1),(0,-26,-26,0)),6*w),'ult':(key(t,T7,(0,16,-58,-20,12,8,0)),key(t,T7,(0,14,-26,0,14,8,0)),0),'faint':(-30*st(.3,.7,t),34*st(.3,.7,t),0)}[kind]   # u: поднять (минус раскрыть вбок), f: отвести назад
        r={}
        for q,x in (('L',1),('R',-1)): r['Wing'+q]=(0,-x*u,x*f); r['Fan'+q]=(0,-x*(u*.3+u2),x*f*.3)
        return r
Q=Sp(B,F_,B_,{'F':[(-.98,-.4),(.36,-.4)],'B':[(-.95,-.4),(.36,-.4)]},
 dict(Hips=.72,Spine=.72,Chest=.95,Neck=.5,Tail1=.2,Tail2=.15,Tail3=.13,Tail4=.13,FUp=.46,FLow=.34,FFoot=.24,FPaw=.34,BUp=.55,BLow=.36,BFoot=.23,BPaw=.34),(2.8,2.1),(.3,-.1),(.45,.8),1.2,
 T=1.2,S=1.5,D=.64,lf=.42,lb=.34,drop=.08,neck=.45,RT=.54,RS=2.2,RD=.26,rf=.9,rb=.75,flex=.8,hop=.18,rdrop=.15,rear=.85,duck=.7,fall=dict(drop=1.15,neck=16,head=10,ff=-62,bf=-52,fy=-.8,by=-.35,tail=-4,roll=6))
BONES,SMOOTH=Q.BONES,6
def weights(V,names,H,T): return Q.weights(V,names,H,T)
def fix(V,W,names):
    k=(st(4.2,4.5,V[:,2])*(V[:,1]<-.9))[:,None]; return W*(1-k)+one(names,'Head')*k
def bind(o,v,near,inv,names):
    n=len(v); x,y,z=v.T; O=lambda q: one(names,q); L=lambda q: np.where((x>0)[:,None],O(q+'L'),O(q+'R'))
    if o in('Eyes','Disk'): return np.tile(O('Head'),(n,1))
    if o=='Tuft': return np.tile(O('Tail4'),(n,1))
    if o=='Nemes': a=(st(4.0,3.3,z)*.6)[:,None]; return O('Head')*(1-a)+O('Neck')*a
    if o=='Gold': return islands(v,inv,lambda q,i: O('Head') if q[:,2].mean()>3 else O(('F' if q[:,1].mean()<.3 else 'B')+('Paw' if q[:,2].mean()<.32 else 'Foot')+('L' if q[:,0].mean()>0 else 'R')))
    if o[:4]=='Wing':
        a=st(.3,1.8,np.linalg.norm((sym(v)-WR_)*A(.6,1,1),axis=1)-1.2)[:,None]; c=st(.0,.45,np.linalg.norm(sym(v)-WR_,axis=1))[:,None]; return O('Chest')*(1-c)+c*(L('Wing')*(1-a)+L('Fan')*a)
    return near(v)
def paw_hit(t):   # привстал и ударил правой лапой
    k=lambda *v: key(t,(0,.3,.46,.56,.7,1),v); b=(k(0,0,-.15,-.2,-.15,0),0,k(0,4,12,14,8,0),k(0,0,8,10,6,0))
    return Q.solve(dict(Hips=(k(0,-13,-5,4,3,0),0,k(0,6,-4,-6,-3,0)),Spine=(k(0,-6,0,4,2,0),0,k(0,8,-5,-7,-4,0)),Chest=(k(0,-8,0,8,5,0),k(0,-8,4,6,3,0),k(0,8,-8,-12,-6,0)),Neck=(k(0,-4,6,6,4,0),0,k(0,-8,8,10,6,0)),Head=(k(0,8,-6,-10,-6,0),0,k(0,-12,8,12,6,0)),Tail1=k(0,10,-10,-8,-3,0),Tail2=(k(0,6,-8,-6,0,0),0,12*S_(t,2)*(1-t)*t*4),Tail3=(0,0,14*S_(t,2,-.1)*(1-t)*t*4),**Q.extra('attack',t)),
      A(0,k(0,.42,-.45,-.7,-.6,0),k(0,.02,-.1,-.26,-.2,0)),{'FR':(k(0,-.25,-1.5,-1.75,-1.6,0),k(0,1.7,1.5,.05,0,0)+.25*max(0,sin(np.pi*np.clip((t-.7)/.3,0,1))),k(0,64,6,0,0,0),k(0,50,-16,0,0,0)),'FL':(k(0,0,-.2,-.35,-.3,0),0,0,0),'BL':b,'BR':b})
ANIMS=Q.anims(paw_hit); SPEED=Q.SPEED; CAM=(3.6,27)
