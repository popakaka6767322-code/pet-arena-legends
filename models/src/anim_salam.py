# Скелет и движения саламандры: ползёт, извиваясь всем телом, прыгает и кусает; пламя на хребте колышется
from rigkit import *
from salam import F_,B_,HO
B={'Hips':(None,(0,1.6,1.45),(0,.7,1.55)),'Spine':('Hips',(0,.7,1.55),(0,-.2,1.6)),'Chest':('Spine',(0,-.2,1.6),(0,-1.1,1.75)),'Neck':('Chest',(0,-1.1,1.75),(0,-1.8,1.95)),'Head':('Neck',(0,-1.8,1.95),(0,-3.3,2.0)),'Jaw':('Head',(0,-1.95,1.8),(0,-3.2,1.7))}
P=[(0,1.8,1.4),(0,2.6,1.1),(0,3.4,.74),(0,4.2,.65),(0,5.3,1.4)]
for i in range(4): B[f'Tail{i+1}']=('Hips' if i==0 else f'Tail{i}',P[i],P[i+1])
B['Blaze']=('Tail4',(0,5.25,1.4),(0,5.7,2.8))
class Sa(Quad):
    def extra(s,kind,t):
        w=S_(t*{'idle':1}.get(kind,2)); r=dict(Blaze=({'run':40,'walk':14}.get(kind,0)+8*S_(t,2),0,6*S_(t,3)))
        return r
    def solve(s,loc,mv,feet):   # тело гнётся волной в стороны, голова смотрит прямо
        c=getattr(s,'wave',0); g=lambda n: A(*(*np.atleast_1d(loc.get(n,0)),0,0)[:3])
        if c:
            for n,z in (('Hips',-.55*c),('Spine',.6*c),('Chest',.55*c),('Neck',-.35*c),('Head',-.3*c),('Tail1',-.6*c),('Tail2',-.7*c)): loc[n]=tuple(g(n)+A(0,0,z))
        loc['Blaze']=tuple(g('Blaze')-A(.8*sum(g(n)[0] for n in ('Hips','Tail1','Tail2','Tail3','Tail4')),0,0)); return Quad.solve(s,loc,mv,feet)
    def walk(s,t): s.wave=17*cos(2*np.pi*(t-.05)); r=Quad.walk(s,t); s.wave=0; return r
    def run(s,t): s.wave=8*S_(t,1,.1); r=Quad.run(s,t); s.wave=0; return r
Q=Sa(B,F_,B_,{'F':[(-1.05,-.3),(.36,-.3)],'B':[(-1.02,-.3),(.36,-.3)]},
 dict(Hips=.7,Spine=.8,Chest=.85,Neck=.65,Head=.7,Tail1=.45,Tail2=.36,Tail3=.25,Tail4=.15,FUp=.36,FLow=.27,FFoot=.21,FPaw=.24,BUp=.4,BLow=.3,BFoot=.21,BPaw=.24),(1.7,1.35),(.3,-.1),(.35,.7),.75,
 T=.95,S=1.25,D=.62,lf=.3,lb=.28,drop=.06,toe=14,neck=.5,RT=.5,RS=1.7,RD=.27,rf=.55,rb=.5,flex=.45,hop=.16,rdrop=.08,rear=.5,duck=.3,tailz=.36,fall=dict(drop=.72,neck=10,head=4,ff=-50,bf=-46,fy=-.45,by=-.25,tail=-3,roll=4))
BONES,SMOOTH=Q.BONES,5
def weights(V,names,H,T): return Q.weights(V,names,H,T)
def fix(V,W,names):
    W=W*np.where(((V[:,2]<.45)&(np.abs(V[:,0])>.42))[:,None]&~np.array([n[1:4] in('Paw','Foo','Low') for n in names]),0,1)+1e-9; W=W/W.sum(1,keepdims=True); k=st(-1.75,-2.1,V[:,1])[:,None]; return W*(1-k)+one(names,'Head')*k
def bind(o,v,near,inv,names):
    n=len(v); O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1))
    if o=='Eyes': return T_('Head')
    if o in('JawBone','Throat'): return T_('Jaw')
    if o=='Claws':
        def f(q,i): c=q.mean(0); return O(Q.paw(c)) if c[2]<.4 else O('Jaw' if q[:,2].max()>HO[2]-.115 and q[:,2].min()>HO[2]-.4 and q[:,0].mean()**2<.4 and np.ptp(q[:,2])<.27 and q[:,2].min()<HO[2]-.25 and abs(q[q[:,2].argmin(),2]-HO[2]+.33)<.06 else 'Head')
        return islands(v,inv,f)
    if o=='Flames': a=st(4.9,5.2,v[:,1])[:,None]; return near(v)*(1-a)+O('Blaze')*a
    return near(v)
def bite(t):   # присела, метнулась вперёд, щёлкнула пастью
    k=lambda *v: key(t,(0,.3,.46,.56,.7,1),v); l=.35*max(0,sin(np.pi*np.clip((t-.28)/.18,0,1)))+.2*max(0,sin(np.pi*np.clip((t-.72)/.27,0,1))); ff=k(0,.05,-.9,-1.05,-1.0,0); b=(k(0,0,-.2,-.3,-.25,0),0,k(0,0,12,14,8,0),k(0,0,10,12,8,0))
    return Q.solve(dict(Hips=(k(0,-3,4,4,3,0),0,k(0,-8,5,8,4,0)),Spine=(k(0,3,2,2,2,0),0,k(0,10,-6,-10,-5,0)),Chest=(k(0,6,-8,-2,0,0),0,k(0,10,-5,-8,-4,0)),Neck=(k(0,8,-14,6,4,0),0,k(0,-8,2,6,3,0)),Head=(k(0,-6,-16,4,0,0),k(0,8,-6,-16,-8,0),k(0,-6,4,12,6,0)),Jaw=k(0,16,42,2,8,0),Tail1=(k(0,10,-8,-6,-2,0),0,k(0,14,-10,-14,-6,0)),Tail2=(k(0,-8,0,4,0,0),0,k(0,18,-12,-18,-8,0)),Tail3=(0,0,k(0,16,-14,-20,-8,0)),Tail4=(0,0,k(0,14,-14,-20,-8,0)),**Q.extra('attack',t)),
      A(0,k(0,.42,-.9,-1.15,-1.0,0),k(0,-.12,.05,-.12,-.1,0)),{'FL':(ff,l,l*30,l*20),'FR':(ff*.8,l*.8,l*26,l*18),'BL':b,'BR':b})
ANIMS=Q.anims(bite); SPEED=Q.SPEED; CAM=(1.9,26)
