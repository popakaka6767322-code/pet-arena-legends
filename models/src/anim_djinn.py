# Скелет и движения джинна: парит, вихрь вместо ног крутится и отстаёт, руки творят ветер
from rigkit import *
from djinn import SH,EL,WR,HA,TW
P_=lambda t: tuple(TW[int(t*25)])
B={'Hips':(None,(0,.06,2.75),(0,.06,3.1)),'Spine':('Hips',(0,.06,3.1),(0,.06,3.5)),'Chest':('Spine',(0,.06,3.5),(0,.04,4.4)),'Neck':('Chest',(0,.04,4.45),(0,-.05,4.85)),'Head':('Neck',(0,-.05,4.85),(0,-.1,5.9)),'Beard':('Head',(0,-.52,4.72),(0,-.5,4.0)),
 'Tail1':('Hips',(0,.06,2.55),P_(.36)),'Tail2':('Tail1',P_(.36),P_(.64)),'Tail3':('Tail2',P_(.64),P_(1.)),'SashF':('Hips',(0,-.4,2.7),(0,-.6,1.7)),'SashB':('Hips',(0,.42,2.7),(0,.6,1.8))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.2,.06,4.35),(.9,.05,4.4)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(1.66,-.72,2.35))):
        B[n+q]=(par+(q if par!='Chest' else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
BONES,SMOOTH,FPS=B,4,30
RAD=dict(Hips=.44,Spine=.45,Chest=.66,Neck=.3,Head=.45,Clav=.38,Arm=.31,Fore=.24,Hand=.2)
class Dj(Bip):
    def extra(s,kind,t,h):
        tr,hd,back,w=s.trail(kind,t,h); f=st(.35,.65,t) if kind=='faint' else 0; c=kind in('idle','walk','run'); g=S_(t); v={'idle':9,'walk':12,'run':9}.get(kind,0); u=8*sin(np.pi*t)*S_(t,3) if not c else 0
        r=dict(Tail1=(-.6*tr+{'run':16,'walk':10}.get(kind,0)+4*g*(kind=='idle')+3*f,0,v*S_(t,1,-.1)+u),Tail2=({'run':14,'walk':8}.get(kind,0)+4*S_(t,1,-.2)*(kind=='idle')-6*f,0,1.3*v*S_(t,1,-.25)+1.3*u),Tail3=({'run':12,'walk':8}.get(kind,0)-4*f,0,1.6*v*S_(t,1,-.4)+1.6*u),Beard=(-.8*(tr+hd)+.4*back+w(.2)-60*f,0,w(.4)))
        r['SashF']=(-.4*tr+{'run':-6}.get(kind,0)+w(0)-6*f,0,.5*w(.2)); r['SashB']=(-.4*tr+{'run':18,'walk':6}.get(kind,0)+w(.1)-8*f,0,.5*w(.3)); return r
    def attack(s,t):   # размахнулся и ударил ладонью ветра с разворота
        return Bip.swipe(s,t)
    def ult(s,t):   # взвился волчком и обрушил бурю
        T=(0,.2,.45,.55,.62,.8,1); k=lambda *v: key(t,T,v); al,ar=s.al,s.ar; w=S_(t*10)*st(.56,.6,t)*st(.82,.7,t)
        a=lambda q: (k(q[0],-20,150,120,60,50,q[0])+2*w,k(q[1],30,44,20,24,26,q[1]),k(q[2],70,10,10,8,12,q[2]),k(q[3],0,-20,10,30,20,q[3]),k(0,0,14,4,0,0,0))
        return s.pose('ult',t,dict(Hips=(k(0,10,-6,10,20,16,0),0,360*st(.2,.6,t)),Spine=k(0,8,-8,8,12,9,0),Chest=k(0,8,-12,10,13,10,0),Head=k(0,-16,12,-14,-24,-18,0)),a(al),a(ar),(0,k(0,.1,0,-.4,-.7,-.5,0),k(0,-.35,1.9,1.5,.3,.2,0)+.04*w))
Q=Dj(B,[(-.4,-.4),(.1,-.4)],RAD,u=1.9,pose=dict(Hips=2,Spine=2,Chest=0,Neck=0,Head=-4),al=(10,12,34,-6,0),T=1.4,RT=.9,lean=14,fly=.75,lie=.82,fist=.2,tip=.15,at=(1.1,1.2,1.3,1.7))
solve=Q.base; weights=Q.weights
def fix(V,W,names):
    k=st(4.75,4.95,V[:,2])[:,None]; return W*(1-k)+one(names,'Head')*k
def bind(o,v,near,inv,names):
    n=len(v); x,y,z=v.T; O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1))
    def tail(z): a=st(2.75,2.3,z)[:,None]; b=st(1.95,1.5,z)[:,None]; c=st(1.1,.75,z)[:,None]; return O('Hips')*(1-a)+a*(O('Tail1')*(1-b)+b*(O('Tail2')*(1-c)+c*O('Tail3')))
    if o in('Eyes','Turban'): return T_('Head')
    if o=='Beard': a=st(4.7,4.2,z)[:,None]; return O('Head')*(1-a)+O('Beard')*a
    if o in('Smoke','Swirl'): return tail(z)
    if o=='Gems': return islands(v,inv,lambda q,i: O('Head' if q[:,2].mean()>5 else 'Chest' if q[:,2].mean()>3.6 else 'Hips'))
    if o=='Gold':
        def f(q,i): c=q.mean(0); s='L' if c[0]>0 else 'R'; return O('Head' if c[2]>4.75 else ('Arm' if c[2]>3.65 else 'Fore')+s if abs(c[0])>.8 else 'Chest' if c[2]>3.6 else 'Hips')
        return islands(v,inv,f)
    if o=='Sash':
        a=st(2.65,2.1,z)[:,None]; b=st(-.25,.25,y)[:,None]; w=O('Hips')*(1-a)+a*(O('SashF')*(1-b)+O('SashB')*b); m=z>3.0; r=w*np.ones((n,1))
        if m.any(): r[m]=near(v[m])
        return r
    return near(v)
ANIMS=Q.anims(3.); SPEED=Q.SPEED; CAM=(3.9,27)
