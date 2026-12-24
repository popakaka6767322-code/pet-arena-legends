# Скелет и движения костяного дракона: тяжёлая поступь, рваные крылья машут на бегу, кусает и выдыхает призрачное пламя
from rigkit import *
from bdragon import F_,B_,HO,WS,WE,WW
B={'Hips':(None,(0,1.7,3.0),(0,.7,3.2)),'Spine':('Hips',(0,.7,3.2),(0,-.3,3.35)),'Chest':('Spine',(0,-.3,3.35),(0,-1.25,3.55)),'Neck':('Chest',(0,-1.25,3.55),(0,-2.08,4.35)),'Neck2':('Neck',(0,-2.08,4.35),(0,-2.55,5.5)),'Head':('Neck2',(0,-2.65,5.65),(0,-4.7,5.4)),'Jaw':('Head',(0,-2.9,5.5),(0,-4.6,4.75))}
P=[(0,2.0,2.9),(0,2.9,2.3),(0,3.7,1.45),(0,4.5,.85),(0,5.4,.55),(0,6.6,.7)]
for i in range(5): B[f'Tail{i+1}']=('Hips' if i==0 else f'Tail{i}',P[i],P[i+1])
for q,x in (('L',1),('R',-1)): m=lambda v: (v[0]*x,*v[1:]); B['Wing'+q]=('Chest',m(WS),m(WW)); B['Fan'+q]=('Wing'+q,m(WW),m((4.7,1.4,5.0)))
class Dr(Quad):
    def extra(s,kind,t):
        b=S_(t); T7=(0,.2,.44,.54,.6,.74,1); w=S_(t*7)*st(.25,.4,t)*st(1,.8,t); q5=(0,.3,.44,.72,1); a6=(0,.3,.46,.56,.7,1)
        u,f,v={'idle':(4*b,2*b,5*S_(t,1,-.15)),'walk':(4*S_(t,2),4,6*S_(t,2,-.15)),'run':(12+24*S_(t),6,22*S_(t,1,-.16)),'attack':(key(t,a6,(0,28,-6,-14,-6,0)),key(t,a6,(0,14,-10,-6,0,0)),0),'hit':(20*sin(np.pi*t),12*sin(np.pi*t),0),'cast':(key(t,q5,(0,-10,26,22,0)),key(t,q5,(0,12,-20,-18,0)),key(t,q5,(0,-6,12,10,0))),
          'buff':(key(t,(0,.28,.66,1),(0,40,40,0))+8*w,key(t,(0,.28,.66,1),(0,-16,-16,0)),14*w),'ult':(key(t,T7,(0,-12,56,-8,-26,-16,0)),key(t,T7,(0,14,-18,-10,0,0,0)),key(t,T7,(0,-10,26,-18,-16,-6,0))),'faint':(-20*st(.3,.68,t),14*st(.3,.7,t),-16*st(.4,.75,t))}[kind]   # u: вверх, f: назад, v: взмах кончиком
        r={}
        for q,x in (('L',1),('R',-1)): r['Wing'+q]=(0,-x*u,x*f); r['Fan'+q]=(0,-x*v,x*f*.4)
        return r
Q=Dr(B,F_,B_,{'F':[(-1.02,-.41),(.5,-.41)],'B':[(-1.02,-.41),(.5,-.41)]},
 dict(Hips=.5,Spine=.6,Chest=.6,Neck=.35,Neck2=.35,Head=.5,Tail1=.35,Tail2=.3,Tail3=.25,Tail4=.2,Tail5=.2,FUp=.3,FLow=.3,FFoot=.24,FPaw=.34,BUp=.32,BLow=.3,BFoot=.23,BPaw=.34),(3.3,2.75),(.3,-.1),(.45,.8),1.1,
 T=1.35,S=1.7,D=.66,lf=.45,lb=.38,drop=.12,toe=16,neck=.55,RT=.66,RS=2.8,RD=.29,rf=.85,rb=.7,flex=.6,hop=.24,rdrop=.18,rear=.8,duck=.5,tailz=.42,fall=dict(drop=.55,neck=62,head=-4,ff=-40,bf=-36,fy=-.6,by=-.3,tail=-2,roll=5))
BONES,SMOOTH=Q.BONES,1
legs=lambda p,c=.0: np.minimum.reduce([cone(p,J[i],J[i+1],r+c,r2+c) for J in (F_,B_) for i,(r,r2) in enumerate(((.28,.3),(.32,.28),(.3,.3),(.5,.6)))])<0
def wing(v,names):
    O=lambda q: one(names,q); L=lambda q: np.where((v[:,0]>0)[:,None],O(q+'L'),O(q+'R')); a=st(2.1,4.2,abs(v[:,0]))[:,None]; return L('Wing')*(1-a)+L('Fan')*a
def weights(V,names,H,T):
    W=Q.weights(V,names,H,T); leg=np.array([Q.leg(n) for n in names]); m=legs(sym(V))|(V[:,2]<.5)&(V[:,1]<2.6); W=W*np.where(m[:,None],leg|(V[:,2:]>2.6),~leg)+1e-12; k=((V[:,2]<.5)&(V[:,1]<2.6)); W[k]*=np.array([n[1:4]=='Paw' for n in names]); return W/W.sum(1,keepdims=True)
def fix(V,W,names):
    p=sym(V); W=W*np.where(((p[:,0]>.88)&(p[:,2]<2.5)&(p[:,1]<1.2))[:,None]&np.isin(names,('Hips','Spine','Chest')),0,1)+1e-9; W=W/W.sum(1,keepdims=True); k=((p[:,1]<-2.3)&(p[:,2]>5.0)|(p[:,1]<-2.9)&(p[:,2]>4.4))*st(5.15,5.45,p[:,2]+.6*(p[:,1]<-2.95))[:]; W=W*(1-k[:,None])+one(names,'Head')*k[:,None]
    m=(np.minimum(cone(p,WS,WE,.3,.3),cone(p,WE,WW,.3,.45))<0)&(p[:,0]>.42)|((p[:,0]>1.0)&(p[:,2]>2.7)&(np.linalg.norm(p-A(*WW),axis=1)<4.8)); return np.where(m[:,None],wing(V,names),W)
def bind(o,v,near,inv,names):
    n=len(v); T_=lambda q: np.tile(one(names,q),(n,1))
    if o in('Eyes','Horns'): return T_('Head')
    if o=='JawBone': return T_('Jaw')
    if o=='Wings': return wing(v,names)
    if o=='Soul': a=st(.4,-.4,v[:,1])[:,None]; return one(names,'Spine')*(1-a)+one(names,'Chest')*a
    return near(v)
def bite(t):   # отвёл шею и бросился зубами вперёд
    k=lambda *v: key(t,(0,.3,.46,.56,.7,1),v); l=.4*max(0,sin(np.pi*np.clip((t-.28)/.17,0,1)))+.25*max(0,sin(np.pi*np.clip((t-.72)/.27,0,1))); ff=k(0,.05,-.8,-.95,-.9,0); b=(k(0,0,-.15,-.25,-.2,0),0,k(0,0,14,16,10,0),k(0,0,10,12,8,0))
    return Q.solve(dict(Hips=k(0,-3,3,4,3,0),Spine=k(0,-4,3,5,3,0),Chest=(k(0,-7,5,8,5,0),0,k(0,6,-3,-5,-2,0)),Neck=(k(0,-40,40,56,40,0),0,k(0,14,-4,-12,-6,0)),Head=(k(0,26,-34,-34,-24,0),k(0,8,-4,-14,-8,0),k(0,-8,2,6,4,0)),Jaw=k(0,22,38,2,8,0),Tail1=k(0,8,-6,-5,-2,0),Tail2=(k(0,5,-5,-4,0,0),0,10*S_(t,2)*(1-t)*t*4),Tail3=(3,0,12*S_(t,2,-.1)*(1-t)*t*4),Tail4=(4*sin(np.pi*t),0,12*S_(t,2,-.2)*(1-t)*t*4),**Q.extra('attack',t)),
      A(0,k(0,.55,-.8,-1.0,-.85,0),k(0,-.05,-.2,-.3,-.22,0)),{'FL':(ff,l,l*40,l*30),'FR':(ff*.75,l*.8,l*36,l*26),'BL':b,'BR':b})
ANIMS=Q.anims(bite,1.2); SPEED=Q.SPEED; CAM=(3.4,38)
