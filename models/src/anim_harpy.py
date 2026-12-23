# Скелет и движения гарпии: висит на взмахах, бьёт когтями с налёта. Взмахи крыльев общие с фениксом
from rigkit import *
from anim_phoenix import Ph
from harpy import ARM,FE,LG,HC
B={'Hips':(None,(0,.08,2.7),(0,.06,3.1)),'Spine':('Hips',(0,.06,3.1),(0,.0,3.6)),'Chest':('Spine',(0,0,3.6),(0,-.0,4.5)),'Neck':('Chest',(0,-.02,4.55),(0,-.18,5.0)),'Head':('Neck',(0,-.18,5.0),(0,-.28,5.9)),'Tail1':('Hips',(0,.36,2.85),(0,.95,2.05)),'Tail2':('Tail1',(0,.95,2.05),(0,1.5,1.25)),'Hair':('Head',(0,.1,5.6),(0,.7,4.6))}
for q,x in (('L',1),('R',-1)):
    a=[(c[0]*x,c[1],c[2]) for c in ARM]; B['Arm'+q]=('Chest',a[0],a[1]); B['Fore'+q]=('Arm'+q,a[1],a[2]); B['Hand'+q]=('Fore'+q,a[2],(4.6*x,.2,6.3)); m=lambda v: (v[0]*x,v[1],v[2]); B['Leg'+q]=('Hips',m(LG[0]),m(LG[1])); B['Shin'+q]=('Leg'+q,m(LG[1]),m(LG[2])); B['Foot'+q]=('Shin'+q,m(LG[2]),(.4*x,-.35,.95))
BONES,SMOOTH,FPS=B,4,30
RAD=dict(Hips=.45,Spine=.4,Chest=.55,Neck=.24,Head=.45,Arm=.2,Leg=.34,Shin=.18,Foot=.14)
class Ha(Ph):
    def extra(s,kind,t,h):
        W={n:v for n,v in Ph.extra(s,kind,t,h).items() if n[:4]!='Tail'}; tr,hd,back,w=s.trail(kind,t,h); f=st(.35,.62,t) if kind=='faint' else 0; b={'idle':1,'walk':1,'run':2}.get(kind,2); g={'walk':8,'run':20}.get(kind,0)
        W.update(Tail1=(-.3*tr+g+4*S_(t,b,-.05)+14*f,0,3*S_(t,b)),Tail2=(5*S_(t,b,-.2)+8*f,0,4*S_(t,b,-.15)),Hair=(-.7*(tr+hd)+.4*back+w(.15)-24*f,0,.5*w(.3))); return W
    def attack(s,t):   # отлетела, вскинула лапы и ударила когтями
        k=lambda *v: key(t,(0,.3,.46,.56,.72,1),v); r=dict(Hips=k(0,14,-34,-44,-20,0),Spine=k(0,8,-6,-8,-4,0),Chest=k(0,6,-2,-4,0,0),Neck=k(0,2,10,14,6,0),Head=k(0,-12,26,34,14,0)); mv=(0,k(0,1.1,-1.3,-1.9,-1.2,0),k(0,.7,.2,-.1,.1,0)); h=s.o['fly']
        a=k(0,0,1,1.05,.5,0); feet={q:(mv[1]+s.u*(.18*x*(1-a)-1.0*a+.08*x*a),h+mv[2]+.16*s.u+.75*s.u*a,18-62*a) for q,x in (('L',1),('R',-.4))}; return s.pose('attack',t,r,mv=mv,feet=feet)
Q=Ha(B,[(-.62,-.46),(.32,-.46)],RAD,pose=dict(Hips=4,Spine=0,Chest=0,Neck=0,Head=-4),fly=1.35,tailz=.2,T=.95,RT=.5,lean=18,lie=.52,hop=1.4,at=(1.2,1.2,1.3,1.7),jaw=0,fist=.1,tip=.1)
solve=Q.base
def weights(V,names,H,T): return Q.weights(V,names,H,T)
def fix(V,W,names):
    p=sym(V); a=st(.42,.72,p[:,0])[:,None]*(V[:,2:]>3.9)*(V[:,2:]<5.0+9*(p[:,:1]>.7)); L=(V[:,0]>0)[:,None]; g=lambda n: np.where(L,one(names,n+'L'),one(names,n+'R')); b=st(1.2,1.5,p[:,0])[:,None]; W=W*(1-a)+a*(g('Arm')*(1-b)+g('Fore')*b)
    k=st(4.85,5.05,V[:,2])[:,None]*(p[:,:1]<.6); return W*(1-k)+one(names,'Head')*k
def bind(o,v,near,inv,names):
    n=len(v); z=v[:,2]; O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1)); s=(v[:,0]>0)[:,None]; L=lambda q: np.where(s,O(q+'L'),O(q+'R'))
    if o=='Eyes': return T_('Head')
    if o=='Gems': return np.where((z>5)[:,None],O('Head'),O('Chest'))
    if o=='Gold': return islands(v,inv,lambda q,i: O('Head' if q[:,2].mean()>5.2 else 'Chest') if q[:,2].mean()>3 else O('Shin'+('L' if q[:,0].mean()>0 else 'R')))
    if o=='Talons': a=st(1.32,1.12,z)[:,None]; return L('Shin')*(1-a)+L('Foot')*a
    if o=='Tail': a=st(2.2,1.8,z)[:,None]; return O('Tail1')*(1-a)+O('Tail2')*a
    if o=='Hair': k=(st(5.6,4.9,z)*st(-.05,.3,v[:,1]))[:,None]; return O('Head')*(1-k)+O('Hair')*k
    if o=='Down':
        a=st(3.5,3.75,z)[:,None]; b=st(2.6,2.35,z)[:,None]; h=st(3.3,2.6,z)[:,None]; W=O('Spine')*(1-h)+O('Hips')*h; W=W*(1-b)+b*(O('Hips')*.25+L('Leg')*.75); return W*(1-a)+O('Chest')*a
    if o[:4]=='Wing':
        q_='L' if v[:,0].mean()>0 else 'R'; q=v*A(1 if q_=='L' else -1,1,1); D=np.stack([blade(q,*it) for it in FE]); r=np.stack([it[0] for it in FE])[D.argmin(0)]; e=np.array([min(((np.linalg.norm(x-(ARM[j]+(ARM[j+1]-ARM[j])*k)),j+k) for j in (0,1) for k in np.linspace(0,1,11)))[1] for x in r])
        w=np.zeros((n,len(names))); b=st(.8,1.2,e); c=st(1.7,2.0,e); w[:,names.index('Arm'+q_)]=1-b; w[:,names.index('Fore'+q_)]=b*(1-c); w[:,names.index('Hand'+q_)]=b*c; return w
    return near(v)
ANIMS=Q.anims(2.7); SPEED=Q.SPEED; CAM=(3.6,30)
