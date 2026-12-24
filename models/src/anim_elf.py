# Скелет и движения эльфийки: стреляет из лука, плащ и пряди запаздывают за телом
from rigkit import *
from elf import SH,EL,WR,HA,BOW
B={'Hips':(None,(0,.06,2.4),(0,.05,2.75)),'Spine':('Hips',(0,.05,2.75),(0,.02,3.25)),'Chest':('Spine',(0,.02,3.25),(0,0,4.1)),'Neck':('Chest',(0,.02,4.15),(0,-.05,4.5)),'Head':('Neck',(0,-.05,4.5),(0,-.05,5.3)),
 'Cape1':('Chest',(0,.45,3.95),(0,.65,3.0)),'Cape2':('Cape1',(0,.65,3.0),(0,.9,1.4)),'SkirtF':('Hips',(0,-.35,2.6),(0,-.6,1.8)),'SkirtB':('Hips',(0,.4,2.6),(0,.65,1.8)),'Lock':('Head',(0,-.35,5.0),(0,-.45,4.0))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.12,.0,4.0),(.5,.02,4.05)),('Arm','Clav',SH,EL),('Fore','Arm',EL,WR),('Hand','Fore',WR,(1.06,-.36,2.12)),('Leg','Hips',(.24,.05,2.35),(.32,-.08,1.45)),('Shin','Leg',(.32,-.08,1.45),(.34,.12,.38)),('Foot','Shin',(.34,.12,.38),(.39,-.5,.08))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
B['Bow']=('HandL',tuple(BOW),tuple(BOW+A(0,0,1.))); B['String']=('Bow',tuple(BOW+A(0,.38,0)),tuple(BOW+A(0,.5,.2)))
BONES,SMOOTH,FPS,FALL=B,3,30,('String',)
RAD=dict(Hips=.42,Spine=.36,Chest=.46,Neck=.2,Head=.45,Clav=.22,Arm=.2,Fore=.16,Hand=.13,Leg=.28,Shin=.2,Foot=.16)
class El(Bip):
    def extra(s,kind,t,h):
        g=lambda n: A(*(*np.atleast_1d(h.get(n,0)),0,0)[:3])[0]; tr=g('Hips')+g('Spine')+g('Chest'); f=kind!='faint'
        w=S_(t,2 if kind in('walk','run') else 1 if kind=='idle' else 3,-.2)*(1 if kind in('idle','walk','run') else sin(np.pi*t)); b={'idle':1.5,'walk':3,'run':6}.get(kind,4)
        back={'walk':10,'run':44}.get(kind,0)+{'attack':8,'cast':12,'buff':22,'ult':30}.get(kind,0)*sin(np.pi*t)**2
        r=dict(Cape1=(-tr*.7*f+back*.6+b*w-(not f)*22*st(.3,.55,t),0,2*w),Cape2=(back*.5-(not f)*6*st(.3,.55,t)+1.6*b*S_(t,2 if kind in('walk','run') else 1,-.35)*(1 if kind in('idle','walk','run') else sin(np.pi*t)),0,2*w),Lock=(-.8*(tr+g('Neck')+g('Head'))*f+back*.4+b*w*.8,0,0),
            SkirtF=({'walk':-7,'run':-22}.get(kind,0)-.4*g('Hips')*f+1.2*w,0,0),SkirtB=({'walk':7,'run':14}.get(kind,0)-.5*g('Hips')*f+2*w,0,0),Bow=0)
        own=sum(A(*h[n])[0] for n in ('ArmL','ForeL','HandL'))+tr   # лук держит свой наклон, как бы ни шла рука
        r['Bow']=({'idle':14,'walk':34,'run':78}.get(kind,14+30*sin(np.pi*t)) if f else 14-90*st(.2,.55,t),0,0)
        if getattr(s,'bow',None) is not None: r['Bow']=s.bow
        r['Bow']=(r['Bow'][0]-own,*r['Bow'][1:]); return r
    def shot(s,kind,t,P,L,R,mv,feet,draw,bowrot):   # натянутая тетива: draw 0..1
        s.bow=bowrot; D,m=s.pose(kind,t,P,L,R,mv,feet); s.bow=None; return D,m,{'String':D['Bow']@A(0,.78*draw,0)}
    def aim(s,t,kind,up=0,hop=0,T=(0,.2,.34,.43,.47,.74,1)):
        k=lambda *v: key(t,T,v); al,ar=s.al,s.ar; q=k(0,.0,.85,1,0,0,0); f=k(0,1,1,1,1,1,0); v=S_(t*12)*st(.465,.485,t)*st(.75,.55,t)
        return s.shot(kind,t,dict(Hips=(k(0,0,-2,-2,-1,-1,0)-.25*up*f,0,-34*f),Spine=(k(0,-2,-3,-3,0,-1,0)-.25*up*f,0,-20*f),Chest=(k(0,-2,-4,-5,-1,-2,0)-.3*up*f,0,-22*f),Neck=(-.1*up*f,0,30*f),Head=(k(0,2,4,5,2,2,0)-.15*up*f,0,44*f)),
            (k(al[0],62,80,82,88,82,al[0]),k(al[1],38,58,60,58,54,al[1]),k(al[2],10,2,0,0,4,al[2]),k(al[3],0,0,0,0,0,al[3]),0),(k(ar[0],80,58,46,10,20,ar[0]),k(ar[1],-30,40,74,96,70,ar[1]),k(ar[2],30,104,124,70,50,ar[2]),k(ar[3],0,0,0,0,0,ar[3]),0),
            (0,s.u*k(0,.04,.08,.1,.04,.05,0),-.05*s.u*f+s.u*(s.leap(t,.18,.74,hop)-.2*(hop>0)*(st(.0,.12,t)*st(.24,.16,t)+st(.7,.78,t)*st(.98,.82,t)))),s.feet(t,k(0,-.3,-.3,-.3,-.3,-.3,0),k(0,.16,.16,.16,.16,.16,0),[(.19,.75,hop*1.15),(.8,.98,.1)] if hop else [(.06,.24,.12),(.8,.98,.1)],[(.18,.73,hop*.95),(.82,1,.08)] if hop else [(.1,.3,.08),(.82,1,.08)]),q,(k(14,0,-up*.8,-up*.8,-up*.8,0,14)+4*v,0,0))
    def attack(s,t): return s.aim(t,'attack')
    def cast(s,t): return s.aim(t,'cast',8)
    def ult(s,t):   # прыжок с выстрелом в воздухе
        return s.aim(t,'ult',-16,1.1,(0,.2,.32,.42,.46,.7,1))
Q=El(B,[(-.72,-.36),(.16,-.36)],RAD,pose=dict(Hips=2,Spine=2,Chest=1,Neck=0,Head=-4),al=(10,16,22,0,0),ar=(4,14,24,0,0),T=1.0,S=1.5,D=.6,lift=.3,RT=.56,RS=2.4,RD=.34,rlift=.55,drop=.07,swing=20,rswing=40,lean=14,lie=.55,fist=.15,tip=.1,at=(1.3,1.4,1.3,1.6))
solve=Q.base; weights=Q.weights
def fix(V,W,names):
    k=st(4.42,4.62,V[:,2])[:,None]; W=W*(1-k)+one(names,'Head')*k; return W/W.sum(1,keepdims=True)
def bind(o,v,near,inv,names):
    n=len(v); z=v[:,2]; O=lambda q: one(names,q)
    if o in('Eyes','Hood','Mask'): k=st(4.12,4.5,z)[:,None] if o=='Hood' else np.ones((n,1)); return O('Chest')*(1-k)+O('Head')*k
    if o=='Hair': k=st(5.0,4.3,z)[:,None]; return O('Head')*(1-k)+O('Lock')*k
    if o=='Bow': return np.tile(O('Bow'),(n,1))
    if o=='String': k=np.clip(1-abs(z-BOW[2])/1.62,0,1)[:,None]; return O('Bow')*(1-k)+O('String')*k
    if o in('Quiver','Arrows'): return np.tile(O('Chest'),(n,1))
    if o=='Gems': return islands(v,inv,lambda q,i: O('Bow' if q[:,0].mean()>.6 else 'Head' if q[:,2].mean()>4.6 else 'Chest' if q[:,2].mean()>3 else 'Hips'))
    if o=='Cape': a=st(3.9,3.5,z)[:,None]; b=st(3.2,2.4,z)[:,None]; return O('Chest')*(1-a)+(O('Cape1')*(1-b)+O('Cape2')*b)*a
    if o=='Skirt':
        a=st(2.6,2.1,z)[:,None]; b=st(-.35,.35,v[:,1])[:,None]; l=st(-.3,.3,v[:,0])[:,None]
        W=O('Hips')*(1-a)+a*((O('SkirtF')*(1-b)+O('SkirtB')*b)*.6+.4*(O('LegL')*l+O('LegR')*(1-l))); W[z>3.2]=np.where((v[:,0]>0)[:,None],O('ClavL'),O('ClavR'))[z>3.2]; return W
    return near(v)
ANIMS=Q.anims(2.6); SPEED=Q.SPEED; CAM=(2.9,22)
