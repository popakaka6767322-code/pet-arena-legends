# Скелет и движения каменного голема: двуногий великан. Каждая глыба твёрдая и держится за одну кость, гнётся только светящаяся сердцевина
from rigkit import *
from golem import RK,HD,brow
try: import golem2      # подробная модель дописывает в RK каменные пальцы
except ImportError: pass
FNG=(8,9,10,11,12,39,40,41,42,69,70,71)
B={'Hips':(None,(0,.1,2.45),(0,.1,2.95)),'Spine':('Hips',(0,.1,2.95),(0,.1,3.6)),'Chest':('Spine',(0,.1,3.6),(0,.05,5.0)),'Head':('Chest',(0,-.15,5.1),(0,-.6,6.3))}
for q,x in (('L',1),('R',-1)):
    for n,par,h,t in (('Clav','Chest',(.7,.1,4.75),(1.8,.05,4.9)),('Arm','Clav',(1.85,.05,4.7),(2.25,0,3.4)),('Fore','Arm',(2.25,0,3.4),(2.42,-.26,1.95)),('Hand','Fore',(2.42,-.26,1.95),(2.44,-.4,1.0)),('Leg','Hips',(.6,.1,2.25),(.8,-.06,1.42)),('Shin','Leg',(.8,-.06,1.42),(.88,.12,.6)),('Foot','Shin',(.88,.12,.6),(.94,-.8,.25))):
        B[n+q]=(par+(q if par in('Clav','Arm','Fore','Leg','Shin') else ''),(h[0]*x,*h[1:]),(t[0]*x,*t[1:]))
BONES,SMOOTH,FPS=B,0,30
SOLE=[(-1.42,-.55),(.72,-.55)]   # носок и пятка от щиколотки
solve=biped(B,SOLE)
FIST=np.array([A(*c)+A(*r)*A(i,j,k)*(.62 if i or j else 1) for c,r,s in RK if s==7 or s in FNG for i in (-1,0,1) for j in (-1,0,1) for k in (-1,0)])
def plant(loc,mv,feet):   # кулак упирается в землю, а не уходит в неё: лишнее забирает локоть
    for q,x in (('L',1),('R',-1)):
        def low(e):
            l=dict(loc); l['Fore'+q]=tuple(A(*loc['Fore'+q])-A(e,0,0)); D,_=solve(l,mv,feet); p=A(*B['Hips'][1])+mv; par='Hips'; z=[]
            for n in ('Spine','Chest','Clav'+q,'Arm'+q,'Fore'+q,'Hand'+q):
                p=p+D[par]@(A(*B[n][1])-A(*B[par][1])); par=n
                if n[:-1] in ('Fore','Hand'): F=FIST[:18] if n[0]=='F' else FIST[18:]; z.append(((F*A(x,1,1)-A(*B[n][1]))@D[n].T+p)[:,2].min())
            return min(z),l
        if low(0)[0]<0:
            a,b=0,95
            for _ in range(9): m=(a+b)/2; a,b=(m,b) if low(m)[0]<0 else (a,m)
            loc=low(b)[1]
    return solve(loc,mv,feet)
MAP={1:'Hips',2:'Spine',24:'Spine',3:'Chest',4:'Chest',5:'Clav',6:'Arm',7:'Fore',**dict.fromkeys(FNG,'Hand'),13:'Leg',14:'Shin',15:'Shin',16:'Foot',17:'Foot',31:'Head',33:'Head',34:'Head',35:'Head'}
def side(n,x): return n+(('L' if x>0 else 'R') if n+'L' in B else '')
def weights(V,names,H,T):
    L=RK+HD; d=np.stack([rock(sym(V),c,r,s) for c,r,s in L]+[brow(sym(V))]); i=d.argmin(0); return np.stack([one(names,side(MAP[L[j][2]] if j<len(L) else 'Head',x)) for j,x in zip(i,V[:,0])])
def fix(V,W,names): return W
RAD=dict(Hips=.7,Spine=.6,Chest=.9,Head=.5,Clav=.5,Arm=.4,Fore=.45,Hand=.4,Leg=.42,Shin=.4,Foot=.35)
def bind(o,v,near,inv,names):
    if o=='Eyes': return np.tile(one(names,'Head'),(len(v),1))
    if o=='Core':
        W=np.stack([1/np.maximum(cone(v,A(*B[n][1]),A(*B[n][2]),1e-3,1e-3)/RAD[n if n in RAD else n[:-1]],.12)**5*(1 if n in RAD else st(-.05,.15,v[:,0]*(1 if n[-1]=='L' else -1))) for n in names],1); return W/W.sum(1,keepdims=True)
    if o=='Metal': return islands(v,inv,lambda q,i: one(names,'Hips' if abs(q.mean(0)[0])<1 else side('Fore',q.mean(0)[0])))
    def f(q,i):    # кристалл держится за глыбу под своим основанием; тот, что в груди, за грудь
        c=q.mean(0)
        if abs(c[0])<.2 and c[1]<-.6 and c[2]<5: return one(names,'Chest')
        w=near(q[np.argsort(q[:,2])[:4]]).mean(0); return one(names,names[int(w.argmax())])
    return islands(v,inv,f)
G=dict(Spine=6,Chest=7,Head=-9)   # чуть ссутулился
def idle(t):   # тяжело дышит, поводит головой, сжимает кулаки
    b=S_(t); c=S_(t,1,-.12)
    return solve(dict(Hips=0,Spine=6-1.5*b,Chest=7-2.5*b,Head=(-9+3*c,0,9*S_(t,1,.3)),**arms((4+2*c,7+2*b,20+3*c,8+6*max(0,S_(t,2)),2.5*b),(4+2*c,7+2*b,20+3*S_(t,1,-.2),8+6*max(0,S_(t,2,.3)),2.5*b))),A(.05*S_(t),0,-.1+.035*b))
WT,WS,WD=1.35,1.55,.6; RT_,RS_,RD_=.74,2.35,.32
def walk(t):   # тяжёлая поступь: плечи против бёдер, вес с ноги на ногу, удар на каждом шаге
    w=S_(t,1,-.05); s=cos(2*np.pi*t); hit=max(0,cos(2*np.pi*(2*t-.07)))**5
    return solve(dict(Hips=(2,3*w,7*s),Spine=(6+2*hit,-2*w,-7*s),Chest=(7+3*hit,-3*w,-11*s),Head=(-10+4*hit,1.5*w,9*s),**arms((4-26*s,9+2*hit,26-10*s,10,3*hit),(4+26*s,9+2*hit,26+10*s,10,3*hit))),A(.2*w,0,-.17+.07*S_(2*t,1,-.17)-.08*hit),{'L':step(t,WS,WD,.45),'R':step(t+.5,WS,WD,.45)})
def run(t):   # разогнался: корпус вперёд, кулаки как молоты
    w=S_(t,1,-.05); s=cos(2*np.pi*(t-.02)); hit=max(0,cos(2*np.pi*(2*t-.1)))**4
    return solve(dict(Hips=(10,3*w,10*s),Spine=(10+3*hit,-2*w,-9*s),Chest=(10+4*hit,-3*w,-16*s),Head=(-24+4*hit,1*w,13*s),**arms((4-52*s,14,62-22*s,12,5),(4+52*s,14,62+22*s,12,5))),A(.12*w,.1,-.27+.17*S_(2*t,1,-.24)-.08*hit),{'L':step(t,RS_,RD_,.75,.1,24),'R':step(t+.5,RS_,RD_,.75,.1,24)})
def slam(t):   # поднял оба кулака над головой и обрушил на землю
    k=lambda *v: key(t,(0,.34,.44,.52,.7,1),v); s=.05*S_(t*9)*st(.52,.53,t)*st(.7,.56,t); I=idle(0); f=(k(0,-.55,-.95,-1.05,-1.0,0),.45*max(0,sin(np.pi*np.clip((t-.32)/.16,0,1)))+.3*max(0,sin(np.pi*np.clip((t-.74)/.24,0,1))),0); r=(k(0,.35,.5,.6,.55,0),.25*max(0,sin(np.pi*np.clip((t-.76)/.22,0,1))),k(0,0,18,30,24,0))
    a=(k(4,168,120,58,54,4),k(7,-6,-4,-6,-5,7),k(20,48,20,4,8,20),k(8,16,4,0,0,8),k(0,14,6,-6,-4,0))
    return plant(dict(Hips=k(0,-10,12,30,26,0),Spine=k(6,-10,16,30,26,6),Chest=k(7,-13,14,28,24,7),Head=k(-9,8,-16,-34,-28,-9),**arms(a)),A(0,k(0,.12,-.3,-.42,-.38,0),k(-.1,.0,-.1,-.62,-.56,-.1)+s),{'L':f,'R':r})
def hit(t):   # качнулся назад, закрылся рукой
    k=lambda *v: key(t,(0,.2,.5,1),v)
    return solve(dict(Hips=(k(0,-8,-3,0),0,k(0,-8,-3,0)),Spine=(k(6,-6,2,6),0,k(0,-9,-3,0)),Chest=(k(7,-10,3,7),k(0,6,2,0),k(0,-14,-4,0)),Head=(k(-9,-26,4,-9),k(0,10,-4,0),k(0,-16,6,0)),**arms((k(4,34,20,4),k(7,30,14,7),k(20,86,52,20),8,k(0,8,3,0)),(k(4,-26,-8,4),k(7,34,16,7),k(20,34,26,20),8,k(0,8,3,0)))),A(k(0,-.1,-.04,0),k(0,.42,.24,0),k(-.1,-.22,-.16,-.1)),{'L':(0,0,0),'R':(k(0,.55,.4,0),.22*max(0,sin(np.pi*np.clip(t/.22,0,1)))+.2*max(0,sin(np.pi*np.clip((t-.55)/.4,0,1))),0)})
def faint(t):   # сила ушла: рухнул на колено, руки повисли, голова упала на грудь, замер камнем
    k=lambda *v: key(t,(0,.2,.45,.56,.75,1),v); s=.04*S_(t*8)*st(.45,.46,t)*st(.62,.48,t)
    return plant(dict(Hips=(k(0,-5,6,10,8,8),k(0,2,3,3,3,3),0),Spine=k(6,-2,10,22,17,17),Chest=(k(7,-6,8,20,16,16),k(0,-3,2,4,4,4),0),Head=(k(-9,-20,4,34,28,30),k(0,6,4,8,9,9),0),**arms((k(4,20,24,52,40,40),k(7,26,14,3,4,4),k(20,40,24,4,8,8),k(8,0,0,0,0,0),k(0,8,0,-8,-7,-7)),(k(4,10,20,54,42,42),k(7,30,16,4,5,5),k(20,30,20,2,6,6),k(8,0,0,0,0,0),k(0,8,0,-8,-7,-7)))),
      A(0,k(0,.12,-.05,-.12,-.1,-.1),k(-.1,-.15,-1.0,-1.08,-1.04,-1.04)+s),{'L':(k(0,0,-.75,-.85,-.85,-.85),.12*max(0,sin(np.pi*np.clip((t-.2)/.2,0,1))),0),'R':(k(0,0,.62,.75,.75,.75),0,k(0,10,58,66,66,66))})
def summon(t):   # топнул и вздёрнул руки: из земли летят камни
    k=lambda *v: key(t,(0,.26,.42,.52,.76,1),v); a=(k(4,24,70,128,120,4),k(7,24,18,26,28,7),k(20,20,60,30,34,20),k(8,0,-20,-30,-20,8),k(0,-6,4,14,12,0)); s=.05*S_(t*9)*st(.42,.44,t)*st(.66,.5,t)
    return plant(dict(Hips=(k(0,6,14,-4,-3,0),k(0,-4,0,0,0,0),0),Spine=k(6,12,14,-4,-2,6),Chest=k(7,14,12,-10,-8,7),Head=k(-9,-20,-24,-8,-8,-9),**arms(a)),A(k(0,-.25,0,0,0,0),k(0,.05,-.15,-.05,-.05,0),k(-.1,-.25,-.5,-.1,-.1,-.1)+s),{'L':(k(0,-.2,-.35,-.35,-.35,0),.7*max(0,sin(np.pi*np.clip((t-.08)/.32,0,1)))+.2*max(0,sin(np.pi*np.clip((t-.8)/.18,0,1))),-14*max(0,sin(np.pi*np.clip((t-.08)/.32,0,1))))})
def beat(t):   # дважды ударил себя в грудь и расправил плечи
    k=lambda *v: key(t,(0,.18,.3,.42,.54,.78,1),v); l=(k(4,50,74,50,40,10,4),k(7,46,14,46,50,42,7),k(20,96,112,96,70,40,20),k(8,8,20,8,0,-10,8),k(0,6,0,6,10,12,0)); r=(k(4,64,50,74,40,10,4),k(7,20,46,14,50,42,7),k(20,110,96,112,70,40,20),k(8,20,8,20,0,-10,8),k(0,0,6,0,10,12,0))
    return solve(dict(Hips=k(0,-2,1,1,-5,-6,0),Spine=k(6,2,5,5,-4,-5,6),Chest=(k(7,-2,3,3,-12,-14,7),0,k(0,8,-8,8,0,0,0)),Head=(k(-9,-8,-2,-2,-20,-24,-9),0,k(0,-6,6,-6,0,0,0)),**arms(l,r)),A(0,k(0,.04,0,0,.08,.08,0),k(-.1,-.16,-.2,-.2,-.02,-.02,-.1)))
def quake(t):   # присел, взлетел и обрушился кулаками
    T=(0,.2,.42,.52,.58,.76,1); k=lambda *v: key(t,T,v); s=.09*S_(t*9)*st(.58,.6,t)*st(.8,.62,t); j=max(0,sin(np.pi*np.clip((t-.22)/.33,0,1))); a=(k(4,-30,172,120,56,52,4),k(7,20,-4,-4,-6,-5,7),k(20,40,40,16,4,8,20),k(8,10,14,0,0,0,8),k(0,-4,16,6,-6,-4,0))
    return plant(dict(Hips=k(0,18,-12,14,32,28,0),Spine=k(6,14,-12,16,30,26,6),Chest=k(7,12,-14,14,28,24,7),Head=k(-9,-26,8,-20,-36,-28,-9),**arms(a)),A(0,k(0,.15,-.35,-.75,-.85,-.8,0),k(-.1,-.62,2.0,.6,-.66,-.6,-.1)+s),{'L':(k(0,0,-.6,-1.0,-1.1,-1.05,0),2.3*j**.8+.3*max(0,sin(np.pi*np.clip((t-.8)/.19,0,1))),24*j),'R':(k(0,0,.2,.3,.35,.3,0),2.2*j**.8+.25*max(0,sin(np.pi*np.clip((t-.82)/.17,0,1))),30*j+k(0,0,0,0,28,24,0))})
ANIMS={'Idle':(3.0,idle),'Walk':(WT,walk),'Run':(RT_,run),'Attack':(1.4,slam),'Hit':(.5,hit),'Faint':(1.5,faint),'Cast':(1.3,summon),'Buff':(1.3,beat),'Ultimate':(1.8,quake)}; SPEED={'Walk':WS/(WD*WT),'Run':RS_/(RD_*RT_)}; CAM=(3.5,27)
