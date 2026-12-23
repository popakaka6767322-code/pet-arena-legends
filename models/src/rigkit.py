# Общий скелет и движения четвероногих. Углы кости: (x,y,z) в градусах; плюс по x опускает морду, z поворачивает вбок, y кренит.
from sdf import *
FPS=30
def rx(d): d=radians(d); return np.array([[1,0,0],[0,cos(d),-sin(d)],[0,sin(d),cos(d)]])
def rz(d): d=radians(d); return np.array([[cos(d),-sin(d),0],[sin(d),cos(d),0],[0,0,1]])
def ry(d): d=radians(d); return np.array([[cos(d),0,sin(d)],[0,1,0],[-sin(d),0,cos(d)]])
def rot(a): a=(*np.atleast_1d(a),0,0)[:3]; return rx(a[0])@rz(a[2])@ry(a[1])
def S_(t,k=1,p=0): return sin(2*np.pi*(k*t+p))
def ang(v): return np.arctan2(v[2],v[1])
def key(t,T,V):   # плавно между ключами
    i=max(0,min(len(T)-2,int(np.searchsorted(T,t,side='right'))-1)); q=np.clip((t-T[i])/(T[i+1]-T[i]),0,1); return V[i]+(V[i+1]-V[i])*q*q*(3-2*q)
def lower(p,a,b,bend,ys):   # часть пасти ниже разреза: a, b и bend как у blade(), которым пасть вырезана
    t=np.clip((p[:,1]-a[0])/(b[0]-a[0]),0,1); return st(ys[0],ys[1],p[:,1])*(p[:,2]<a[1]+(b[1]-a[1])*t+bend*t*t)
def one(names,n): return np.eye(len(names))[names.index(n)]
def islands(v,inv,f): return np.stack([f(v[inv==i],inv==i) for i in range(inv.max()+1)])[inv]

def tailup(D,p,v,gap):   # хвост ложится на землю, а не уходит в неё: приподнимаем кость на сколько нужно
    if (p+D@v)[2]>=gap: return D
    a,b,s=0,95,1 if (D@v)[1]>0 else -1
    for _ in range(8): m=(a+b)/2; a,b=(m,b) if (p+rx(s*m)@D@v)[2]<gap else (a,m)
    return rx(s*b)@D

def biped(B,SOLE,tailz=None):
    """Двуногий: туловище и руки по углам, ноги считаются так, чтобы ступня стояла где надо. SOLE: носок и пятка от щиколотки, feet: (вперёд-назад, выше, наклон ступни)."""
    gr=-SOLE[0][1]
    def solve(loc,mv,feet={}):
        D={}; P={}
        for n,(par,h,t) in B.items():
            if n in D: continue
            D[n]=(D[par] if par else np.eye(3))@rot(loc.get(n,0)); P[n]=P[par]+D[par]@(A(*h)-A(*B[par][1])) if par else A(*h)+mv
            if tailz and n[:4]=='Tail': D[n]=tailup(D[n],P[n],A(*t)-A(*h),tailz)
            if n[:-1]!='Leg': continue
            q=n[-1]; J=[A(*B[k+q][1]) for k in ('Leg','Shin','Foot')]; dy,dz,a=feet.get(q,(0,0,0)); R=rx(a); dz=max(dz,max(-(y*R[2,1]+z*R[2,2]) for y,z in SOLE)-gr)
            an=J[2]+A(0,dy,dz); v=an-P[n]; l1,l2=[np.linalg.norm((J[i+1]-J[i])[1:]) for i in (0,1)]; L=np.linalg.norm(v[1:]); m=min(L,(l1+l2)*.998); u=ang(v)-np.arccos(np.clip((l1*l1+m*m-l2*l2)/(2*l1*m),-1,1)); kn=P[n]+A(0,cos(u),sin(u))*l1
            D[n]=rx(np.degrees(u-ang(J[1]-J[0]))); D['Shin'+q]=rx(np.degrees(ang(an-kn)-ang(J[2]-J[1]))); D['Foot'+q]=R; P['Shin'+q]=P[n]+D[n]@(J[1]-J[0]); P['Foot'+q]=P['Shin'+q]+D['Shin'+q]@(J[2]-J[1])
        return D,mv
    return solve
def arms(l,r=None):   # l, r: (плечо вперёд, в сторону, локоть, кисть, наплечник вверх)
    o={}
    for q,x,v in (('L',1,l),('R',-1,r or l)): o['Arm'+q]=(-v[0],-x*v[1],0); o['Fore'+q]=(-v[2],0,0); o['Hand'+q]=(-v[3],0,0); o['Clav'+q]=(0,-x*(v[4] if len(v)>4 else 0),0)
    return o
def step(ph,S,Dd,lift,mid=0,toe=16):   # ступня: пятка, вся подошва, носок, перенос
    ph%=1
    if ph<Dd: q=ph/Dd; return (mid-S/2+S*q,0,-toe*.7*st(.14,0,q)+toe*1.3*st(.72,1,q))
    q=(ph-Dd)/(1-Dd); e=q*q*(3-2*q); return (mid+S/2-S*e,lift*sin(np.pi*q)**.9,toe*1.3*(1-q)**2+toe*1.6*sin(np.pi*q)*(1-q)-toe*.7*q**3)

class Quad:
    """bones: туловище; F, B: пять точек передней и задней лапы (x>0); sole: точки подошвы (y,z) от голеностопа."""
    def __init__(s,bones,F,B,sole,rad,cutz,fy,by,lowz,**o):
        s.o=dict(T=1.,S=1.5,D=.62,lf=.42,lb=.34,drop=.1,fold=1.,toe=20,RT=.5,RS=2.,RD=.25,rf=.95,rb=.8,rdrop=.17,hop=.19,flex=1.,neck=1.,earz=False,mf=-.15,mb=-.12); s.o.update(o)
        s.sole,s.rad,s.cut=sole,rad,(cutz,fy,by,lowz); s.BONES=dict(bones); s.LEG={}; s.FK={}
        for q,x in (('L',1),('R',-1)):
            for k,par,J in (('F','Chest',F),('B','Hips',B)):
                J=[(j[0]*x,j[1],j[2]) for j in J]; s.LEG[k+q]=J
                for i,n in enumerate(('Up','Low','Foot','Paw')): s.BONES[k+n+q]=(par if i==0 else k+('Up','Low','Foot')[i-1]+q,J[i],J[i+1])
        s.names=list(s.BONES); s.leg=lambda n: n[1:-1] in ('Up','Low','Foot','Paw')
    def weights(s,V,names,H,T):
        W=np.zeros((len(V),len(names))); cz,fy,by,lz=s.cut
        for i,n in enumerate(names):
            r=s.rad.get(n) or s.rad.get(n[:-1])
            if not r: continue                      # уши, челюсть и крылья привязываем отдельно
            w=1/np.maximum(cone(V,H[i],T[i],1e-3,1e-3)/r,.12)**5
            if s.leg(n):
                w=w*st(-.05,.12,V[:,0]*(1 if n[-1]=='L' else -1))*np.where(V[:,2]>lz,st(*(fy if n[0]=='F' else by),V[:,1]),1)
                if n[1:3]=='Up': w=w*st(*cz,V[:,2])*st(.1,.5,np.abs(V[:,0]))   # лопатка и бедро не тянут спину и живот
            W[:,i]=w
        return W/W.sum(1,keepdims=True)
    def paw(s,c): return min((n for n in s.names if n[1:-1]=='Paw'),key=lambda n:np.linalg.norm(A(*s.BONES[n][2])-c))
    def solve(s,loc,mv,feet):
        """Поворот каждой кости и сдвиг корня. Лапы считаются так, чтобы стопа стояла точно там, где надо."""
        D={}; P={}; B=s.BONES
        if 'Neck2' in B and 'Neck' in loc: loc['Neck']=A(*np.atleast_1d(loc['Neck']))/2; loc['Neck2']=loc['Neck']
        for n,(par,h,t) in B.items():
            if n in D: continue            # ниже плеча и бедра уже посчитано
            D[n]=(D[par] if par else np.eye(3))@rot(loc.get(n,0)); P[n]=P[par]+D[par]@(A(*h)-A(*B[par][1])) if par else A(*h)+mv
            if s.o.get('tailz') and n[:4]=='Tail': D[n]=tailup(D[n],P[n],A(*t)-A(*h),s.o['tailz'])
            if n[1:-1]!='Up': continue
            k,q=n[0],n[-1]; J=[A(*j) for j in s.LEG[k+q]]; dy,dz,foot,paw=feet.get(k+q,(0,0,0,0)); R=rx(paw)
            dz=max(dz,max(-(y*R[2,1]+z*R[2,2]) for y,z in s.sole[k])-J[3][2])     # подошва не уходит в землю
            wr=J[3]+A(0,dy,dz)+rx(foot)@(J[2]-J[3]); hip=P[n]; v=wr-hip; l1,l2=[np.linalg.norm((J[i+1]-J[i])[1:]) for i in (0,1)]
            L=np.linalg.norm(v[1:]); m=min(L,(l1+l2)*.998); b=np.arccos(np.clip((l1*l1+m*m-l2*l2)/(2*l1*m),-1,1)); u=ang(v)+(b if k=='F' else -b)
            kn=hip+A(0,cos(u),sin(u))*l1; s.FK[k+q]=max(0,L-(l1+l2)*.998)
            D[n]=rx(np.degrees(u-ang(J[1]-J[0]))); D[k+'Low'+q]=rx(np.degrees(ang(wr-kn)-ang(J[2]-J[1]))); D[k+'Foot'+q]=rx(foot); D[k+'Paw'+q]=R
            for a,b_,c in (('Low','Up',0),('Foot','Low',1),('Paw','Foot',2)): P[k+a+q]=P[k+b_+q]+D[k+b_+q]@(J[c+1]-J[c])
        return D,mv
    def ears(s,l,r=None): r=l if r is None else r; return dict(EarL=(0,0,-l),EarR=(0,0,r)) if s.o['earz'] else dict(EarL=l,EarR=r)
    def extra(s,kind,t): return {}
    def idle(s,t):
        b=S_(t); n=s.o['neck']
        return s.solve(dict(Hips=.4*b,Spine=-.8*b,Chest=-1.2*b,Neck=2.2*n*S_(t,1,-.12),Head=(-1.5*n*S_(t,1,-.2),0,3*S_(t,1,.3)),Jaw=3+3*S_(t,2),Tail1=(2*b,0,6*b),Tail2=(0,0,9*S_(t,1,-.12)),Tail3=(0,0,12*S_(t,1,-.25)),Tail4=(3*S_(t,1,.1),0,12*S_(t,1,-.35)),Tail5=(5*S_(t,1,-.1),0,14*S_(t,1,-.45)),
            **s.ears(-4*max(0,S_(t,2,.1))**3,-6*max(0,S_(t,2,.55))**3),**s.extra('idle',t)),A(.03*S_(t,1,.2),0,.045*b),{})
    def step(s,ph,k):
        o=s.o; ph%=1; f=k=='F'; a0=(16 if f else 14)*o['fold']; q=ph/o['D']
        if q<1: return (-o['S']/2+o['S']*q,0,a0*st(.7,1,q),o['toe']*st(.75,1,q))
        q=(ph-o['D'])/(1-o['D']); e=q*q*(3-2*q); l=sin(np.pi*q)**.9
        return (o['S']/2-o['S']*e,.1*(1-q)+(o['lf'] if f else o['lb'])*l,a0*(1-q)+(55 if f else 30)*o['fold']*l*(1-.35*q),o['toe']*(1-q)**2+(38 if f else 25)*o['toe']/20*l*(1-q*1.2))
    def walk(s,t):
        n=s.o['neck']; feet={k+q:s.step(t+p,k) for k,q,p in (('B','L',0),('F','L',.75),('B','R',.5),('F','R',.25))}
        return s.solve(dict(Hips=(0,2.5*S_(t,1,.1),3*S_(t,1,.25)),Spine=(0,0,-3*S_(t,1,.25)),Chest=(1.2*S_(t,2,.1),-3*S_(t,1,.1),-3*S_(t,1,.2)),Neck=(4+2.5*n*S_(t,2,.2),0,2*S_(t,1,.2)),Head=(-3-2*n*S_(t,2,.1),0,1.5*S_(t,1,.2)),Jaw=4+3*S_(t,2),
            Tail1=(-4,0,7*S_(t,1,.1)),Tail2=(0,0,9*S_(t,1,-.05)),Tail3=(0,0,12*S_(t,1,-.18)),Tail4=(4*S_(t,2),0,12*S_(t,1,-.3)),Tail5=(5*S_(t,2,-.2),0,14*S_(t,1,-.42)),**s.ears(4*S_(t,2)),**s.extra('walk',t)),A(.05*S_(t,1,.3),0,-s.o['drop']+.05*S_(t,2,.05)),feet)
    def gallop(s,ph,k,mid):   # лапа толкается часть цикла, остальное время летит вперёд поджатой
        o=s.o; ph%=1; f=k=='F'; S,D,F,G=o['RS'],o['RD'],o['fold'],o['toe']/20
        if ph<D: q=ph/D; return (mid-S/2+S*q,0,24*F*st(.55,1,q),24*G*st(.6,1,q))
        q=(ph-D)/(1-D); l=sin(np.pi*min(1,q*1.04)**.8)
        return (mid+S/2-S*st(0,.94,q)-.25*l*(q>.5)*st(.5,.8,q),(o['rf'] if f else o['rb'])*l,24*F*(1-q)**2+(75 if f else 38)*F*l*(1-.55*q),24*G*(1-q)**2+(55 if f else 34)*G*l*(1-1.25*q))
    def run(s,t):
        o=s.o; c=lambda p: cos(2*np.pi*(t-p)); fx=c(.93)*o['flex']; up=c(.12)*o['flex']; n=o['neck']      # fx: спина сжата или вытянута, up: перед выше зада
        feet={'BL':s.gallop(t,'B',o['mb']),'BR':s.gallop(t-.1,'B',o['mb']),'FL':s.gallop(t-.45,'F',o['mf']),'FR':s.gallop(t-.56,'F',o['mf'])}
        return s.solve(dict(Hips=1-11*fx-6*up,Spine=1+15*fx,Chest=6*fx,Neck=19*n-7*fx+4*up,Head=-17*n-1*fx+2*up,Jaw=9+5*c(.3),Tail1=-8+9*c(.2),Tail2=(-6+10*c(.32),0,4*S_(t)),Tail3=(-2+12*c(.44),0,6*S_(t,1,-.1)),Tail4=(8+12*c(.55),0,6*S_(t,1,-.2)),Tail5=(8+13*c(.67),0,7*S_(t,1,-.3)),
            **s.ears(-20-6*c(.25),-20-6*c(.3)),**s.extra('run',t)),A(0,.1*c(.5),-o['rdrop']+o['hop']*c(.88)),feet)
    def stride(s,ph,D,y0,y1,K,z=0):
        """Лапа со своим рисунком: ph<D стоит и едет от y0 до y1, дальше летит по ключам K=(время, y, подъём, стопа, пальцы); z: высота тела над землёй."""
        ph%=1; T,Y,L,F,P=K
        if ph<D: q=ph/D; return (y0+(y1-y0)*q,0,F[0]*st(.5,1,q),P[0]*st(.55,1,q))
        return (key(ph,T,Y),key(ph,T,L)+z*sin(np.pi*(ph-D)/(1-D))**.5,key(ph,T,F),key(ph,T,P))
    def hit(s,t):   # отшатнулся, мотнул головой, вернулся
        k=lambda *v: key(t,(0,.2,.45,1),v); n=s.o['neck']; w=S_(t*2.5)*(1-t)
        return s.solve(dict(Hips=(k(0,5,3,0),0,k(0,-5,-2,0)),Spine=(k(0,-5,-2,0),0,k(0,-4,-2,0)),Chest=(k(0,-9,-3,0),k(0,7,3,0),k(0,-4,-2,0)),Neck=(k(0,-20,-2,0)*n,0,k(0,-14,6,0)),Head=(k(0,-10,12,0),12*w,k(0,-18,8,0)),Jaw=k(0,26,10,0),Tail1=k(0,-16,-6,0),Tail2=(k(0,-14,0,0),0,10*w),Tail3=(k(0,-12,8,0),0,14*w),Tail4=(k(0,-10,10,0),0,14*w),Tail5=(0,0,14*w),
            **s.ears(k(0,-38,-26,0)),**s.extra('hit',t)),A(k(0,.12,.05,0),k(0,.5,.3,0),k(0,-.28,-.2,0)),{'FL':(0,0,0,0),'FR':(k(0,.1,.35,0),.4*max(0,sin(np.pi*np.clip(t/.45,0,1))),k(0,40,0,0),k(0,30,0,0))})
    def faint(s,t): # лапы подкосились, лёг на живот, голова на земле
        o=s.o; f=o['fall']; k=lambda *v: key(t,(0,.22,.55,.68,.85,1),v); n=k(0,-12,f['neck']*.5,f['neck']*.7,f['neck'],f['neck'])
        r=k(0,0,.8,1,1,1); fe=lambda x,d: (x*r,f.get('dz',0)*r,f['ff' if d=='F' else 'bf']*r,f.get('paw',0)*r)
        return s.solve(dict(Hips=(k(0,-3,6,2,f.get('pitch',0),f.get('pitch',0)),k(0,2,7,f.get('roll',4),f.get('roll',4),f.get('roll',4)),0),Spine=k(0,4,-4,0,0,0),Chest=k(0,6,2,2,2,2),Neck=(n,0,k(0,-6,4,9,9,9)),Head=(k(0,14,-10,-f['neck']*.35,f['head'],f['head']),k(0,0,8,14,16,16),0),Jaw=k(0,14,18,10,12,12),
            Tail1=k(0,-8,14,f['tail'],f['tail'],f['tail']),Tail2=(k(0,-6,10,f['tail']*.5,f['tail']*.5,f['tail']*.5),0,k(0,0,8,14,14,14)),Tail3=(f.get('tip',0)*r,0,k(0,0,8,16,16,16)),Tail4=(k(0,0,10,0,-14,-14),0,12*r),Tail5=(k(0,0,10,0,-22,-22),0,12*r),
            **s.ears(k(0,-20,-26,-30,-26,-26)),**s.extra('faint',t)),A(0,k(0,.1,0,-.1,-.1,-.1),k(0,-.15,-f['drop']*.8,-f['drop']-.04,-f['drop'],-f['drop'])),{'FL':fe(f['fy'],'F'),'FR':fe(f['fy']*.72,'F'),'BL':fe(f['by'],'B'),'BR':fe(f['by']*.6,'B')})
    def cast(s,t):   # набрал воздуха, выбросил вперёд и держит
        k=lambda *v: key(t,(0,.3,.44,.72,1),v); o=s.o; n=o['neck']; w=S_(t*9)*2*st(.42,.5,t)*st(.78,.68,t); b=(0,0,k(0,0,8,8,0),k(0,0,6,6,0))
        return s.solve(dict(Hips=k(0,7,-3,-3,0),Spine=k(0,-6,3,3,0),Chest=k(0,-9,5,4,0),Neck=(k(0,-26,12,10,0)*n,0,w),Head=(k(0,8,-14,-12,0),0,w),Jaw=k(0,4,34,30,0),Tail1=k(0,12,-10,-8,0),Tail2=(k(0,8,-8,-6,0),0,6*S_(t,2)*t*(1-t)*4),Tail3=k(0,8,-10,-6,0),Tail4=k(0,8,-6,-4,0),Tail5=k(0,8,-6,-4,0),
            **s.ears(k(0,-10,-30,-26,0)),**s.extra('cast',t)),A(0,k(0,.42,-.4,-.36,0),k(0,-.22,-.1,-.12,0)),{'BL':b,'BR':b})
    def buff(s,t):   # выпрямился, задрал голову, встряхнулся
        k=lambda *v: key(t,(0,.28,.66,1),v); n=s.o['neck']; w=S_(t*8)*st(.5,.6,t)*st(.95,.8,t)
        return s.solve(dict(Hips=(k(0,-5,-5,0),5*w,0),Spine=(k(0,-4,-4,0),4*w,0),Chest=(k(0,-9,-9,0),-6*w,0),Neck=(k(0,-24,-26,0)*n,-7*w,0),Head=(k(0,-20,-24,0),-9*w,4*w),Jaw=k(0,20,26,0),Tail1=k(0,-14,-14,0),Tail2=(k(0,-8,-8,0),0,9*w),Tail3=(k(0,-6,-6,0),0,12*w),Tail4=(-6*st(0,.3,t)*st(1,.7,t),0,12*w),Tail5=(0,0,12*w),
            **s.ears(k(0,-22,-24,0)+6*w),**s.extra('buff',t)),A(.04*w,k(0,.08,.08,0),k(0,.05,.05,0)),{})
    def ult(s,t):    # поднялся на дыбы и обрушился
        T=(0,.2,.44,.54,.6,.74,1); k=lambda *v: key(t,T,v); o=s.o; n=o['neck']; q=o.get('rear',1); u=o.get('duck',1); up=k(0,0,1,.35,0,0,0)*q; w=S_(t*10)*2*st(.58,.62,t)*st(.8,.7,t)
        f=lambda e: (-.35*up*e,2.3*up*e,58*up*e,46*up*e); b=(0,0,k(0,6,0,10,12,8,0),k(0,0,0,8,10,6,0))
        return s.solve(dict(Hips=k(0,8*u,-40*q,-14*q,6,4,0),Spine=k(0,5*u,-7,-3,4,2,0),Chest=k(0,6*u,-6,0,7*u,5*u,0),Neck=(k(0,10*u,-8,8,24*u,16*u,0)*n,0,w),Head=(k(0,-6,10,-12,-20,-12,0),0,w),Jaw=k(0,4,34,36,14,10,0),Tail1=k(0,10,14,-16,-14,-6,0),Tail2=k(0,6,12,-10,-12,-4,0),Tail3=(k(0,6,12,-10,-10,0,0),0,8*S_(t,2)*t*(1-t)*4),Tail4=k(0,6,8,-10,-6,0,0),Tail5=k(0,6,8,-10,-6,0,0),
            **s.ears(k(0,-26,-34,-34,-30,-18,0)),**s.extra('ult',t)),A(0,k(0,.35,.25,-.35,-.5,-.35,0),k(0,-.42*u,.12,-.05,-.4*u,-.25*u,0)),{'FL':f(1),'FR':f(.86),'BL':b,'BR':b})
    def anims(s,attack,at=1.1):
        o=s.o; s.SPEED={'Walk':o['S']/(o['D']*o['T']),'Run':o['RS']/(o['RD']*o['RT'])}
        return {'Idle':(2.4,s.idle),'Walk':(o['T'],s.walk),'Run':(o['RT'],s.run),'Attack':(at,attack),'Hit':(.5,s.hit),'Faint':(1.4,s.faint),'Cast':(1.1,s.cast),'Buff':(1.2,s.buff),'Ultimate':(1.5,s.ult)}
def ear(V,p,x,b):   # b: клинок, которым вылеплено ухо
    u=A(*b[1])-A(*b[0]); return st(.08,.42,(p-A(*b[0]))@u/(u@u))*(V[:,0]*x>0)*(blade(p,*b)<.05)

class Bip:
    """Двуногий с общими движениями. B: кости с именами Hips, Spine, Chest, Neck, Head, Clav/Arm/Fore/Hand, Leg/Shin/Foot + L или R; остальное (плащ, оружие) добавляет extra.
    pose: спокойный наклон корпуса, al и ar: руки в покое, fly: высота парения (ноги свисают), lie: на какой высоте таз у лежащего."""
    def __init__(s,B,SOLE,rad,**o):
        s.o=dict(pose=dict(Hips=4,Spine=4,Chest=5,Neck=-2,Head=-8),al=(8,10,30,6,0),ar=None,T=1.,S=1.3,D=.6,lift=.4,RT=.6,RS=2.,RD=.34,rlift=.6,drop=.12,swing=24,rswing=46,lean=16,heavy=0,fly=0,lie=.5,jaw=1,hop=1.,at=(1.1,1.1,1.2,1.6),fist=.25,tip=.1); s.o.update(o)
        s.B,s.rad,s.base=B,rad,biped(B,SOLE,s.o.get('tailz')); s.names=list(B); s.chain={}
        for q in 'LR':
            n='Hand'+q; c=[]
            while n!='Hips': c=[n]+c; n=B[n][0]
            s.chain[q]=c
        s.u=s.o.get('u') or np.linalg.norm(A(*B['LegL'][1])-A(*B['FootL'][1])); s.hz=B['Hips'][1][2]; s.al=s.o['al']; s.ar=s.o['ar'] or s.al
    def extra(s,kind,t,h): return {}
    def held(s,h,q,deg):   # то, что в руке, держит свой наклон, как бы ни шла рука
        return (deg-sum(A(*np.atleast_1d(h.get(n,0)))[0] for n in ('Hips','Spine','Chest','Arm'+q,'Fore'+q,'Hand'+q)),0,0)
    def trail(s,kind,t,h):  # для плащей, волос и юбок: наклон корпуса, насколько отнесло назад, колыхание с опозданием
        g=lambda n: A(*np.atleast_1d(h.get(n,0)))[0]; c=kind in('idle','walk','run'); e=1 if c else sin(np.pi*t); f=kind!='faint'
        w=lambda p,k=0: S_(t,2 if kind in('walk','run') and not s.o['fly'] else 1 if c else 3,-.2-p)*e*{'idle':1.5,'walk':3,'run':6}.get(kind,4)
        return (g('Hips')+g('Spine')+g('Chest'))*f,(g('Neck')+g('Head'))*f,{'walk':10,'run':44}.get(kind,0)+{'attack':8,'cast':12,'buff':22,'ult':30}.get(kind,0)*sin(np.pi*t)**2,w
    def pose(s,kind,t,P={},L=None,R=None,mv=(0,0,0),feet=None,J=0):   # P: добавки к спокойной позе
        loc={n:tuple(A(v,0,0)+A(*(*np.atleast_1d(P.get(n,0)),0,0)[:3])) for n,v in s.o['pose'].items()}; loc.update({n:v for n,v in P.items() if n not in loc})
        if 'Jaw' in s.B: loc['Jaw']=J*s.o['jaw']
        loc.update(arms(L or s.al,R or s.ar)); loc.update(s.extra(kind,t,loc)); mv=A(*mv)+A(0,0,s.o['fly'] or -s.o['drop'])
        if s.o['fly'] and feet is None: h=s.o['fly']; g=np.radians(loc['Hips'][0]); feet={q:(mv[1]+s.u*(.18*x+sin(g)*.8),mv[2]+.16*s.u+(1-cos(g))*s.u*.7,min(100,18+loc['Hips'][0])) for q,x in (('L',1),('R',-.4))}
        for q in 'LR' if kind!='faint' else '':   # кисть упирается в землю, а не уходит в неё: лишнее забирает локоть
            def low(e):
                l=dict(loc); l['Fore'+q]=tuple(A(*loc['Fore'+q])-A(e,0,0)); D,_=s.base(l,mv,feet or {}); p=A(*s.B['Hips'][1])+mv; par='Hips'
                for n in s.chain[q]: p=p+D[par]@(A(*s.B[n][1])-A(*s.B[par][1])); par=n
                return min(p[2]-s.o['fist'],(p+D[par]@(A(*s.B[par][2])-A(*s.B[par][1])))[2]-s.o['tip']),l
            if low(0)[0]<0:
                a,b=0,95
                for _ in range(8): m=(a+b)/2; a,b=(m,b) if low(m)[0]<0 else (a,m)
                loc=low(b)[1]
        return s.base(loc,mv,feet or {})
    def mixa(s,a,k): return tuple(x+(y-x)*k for x,y in zip((*s.al,0)[:5],(*a,0)[:5]))
    def keys(s,t,T,*rows): return tuple(key(t,T,r) for r in rows)
    def weights(s,V,names,H,T):
        W=np.zeros((len(V),len(names)))
        for i,n in enumerate(names):
            r=s.rad.get(n) or s.rad.get(n[:-1])
            if not r: continue
            w=1/np.maximum(cone(V,H[i],T[i],1e-3,1e-3)/r,.12)**5
            if n[-1] in 'LR': w=w*st(-.05,.1,V[:,0]*(1 if n[-1]=='L' else -1))
            W[:,i]=w
        return W/W.sum(1,keepdims=True)
    def arm(s,a,*d): return tuple(x+y for x,y in zip((*a,0)[:5],(*d,0,0,0,0,0)[:5]))
    def idle(s,t):
        b=S_(t); c=S_(t,1,-.15); L=s.arm(s.al,3*c,2*b,4*c,4*c,2*b); R=s.arm(s.ar,3*c,2*b,4*S_(t,1,-.25),4*c,2*b)
        return s.pose('idle',t,dict(Spine=-1.2*b,Chest=-2*b,Neck=1*c,Head=(2*c,2*S_(t,1,.2),7*S_(t,1,.3))),L,R,(.03*s.u*b,0,(.12 if s.o['fly'] else .025)*s.u*S_(t,1,.1)),J=3+3*b)
    def walk(s,t):
        o=s.o; w=S_(t,1,-.05); c=cos(2*np.pi*t); b=S_(t,2,-.15); hit=max(0,cos(2*np.pi*(2*t-.07)))**5*o['heavy']; k=o['swing']
        if o['fly']: return s.pose('walk',t,dict(Hips=(o['lean']+2*b,3*w,0),Chest=-2*b,Neck=-4,Head=(-o['lean']*.7,0,3*w)),s.arm(s.al,-10+5*w,4,0,-8),s.arm(s.ar,-10-5*w,4,0,-8),(.05*s.u*w,0,.08*s.u*b),J=3)
        return s.pose('walk',t,dict(Hips=(2,3*w,6*c),Spine=(1+2*hit,-1.5*w,-6*c),Chest=(1+1.5*b+3*hit,-2*w,-9*c),Neck=(0,0,3*c),Head=(-2-1.5*b+3*hit,1.5*w,6*c)),s.arm(s.al,-k*c,2,-k*.4*c),s.arm(s.ar,k*c,2,k*.4*c),(.09*s.u*w,0,-.03*s.u+.03*s.u*b-.05*hit),{'L':step(t,o['S'],o['D'],o['lift']),'R':step(t+.5,o['S'],o['D'],o['lift'])},J=3)
    def run(s,t):
        o=s.o; w=S_(t,1,-.05); c=cos(2*np.pi*(t-.02)); b=S_(t,2,-.22); k=o['rswing']; l=o['lean']
        if o['fly']: return s.pose('run',t,dict(Hips=(l*2.6+3*b,6*w,0),Chest=6-2*b,Neck=-14,Head=(-l*1.6,-3*w,0)),s.arm(s.al,-40+6*b,8,-14,-20),s.arm(s.ar,-40+6*b,8,-14,-20),(.08*s.u*w,0,.09*s.u*b),J=8)
        return s.pose('run',t,dict(Hips=(l*.6+2*b,3*w,8*c),Spine=(l*.4,-2*w,-8*c),Chest=(l*.3+3*b,-3*w,-11*c),Neck=(-l*.4,0,4*c),Head=(-l*.8-3*b,2*w,7*c)),s.arm(s.al,-k*c,6,34-k*.4*c,4),s.arm(s.ar,k*c,6,34+k*.4*c,4),(.05*s.u*w,.05*s.u,-.1*s.u+.09*s.u*b),{'L':step(t,o['RS'],o['RD'],o['rlift'],.08*s.u,26),'R':step(t+.5,o['RS'],o['RD'],o['rlift'],.08*s.u,26)},J=10+4*b)
    def leap(s,t,a,b,h): return h*max(0,sin(np.pi*np.clip((t-a)/(b-a),0,1)))
    def feet(s,t,yl,yr,jl,jr):   # y стоп по ключам и подъёмы (a, b, высота)
        if s.o['fly']: return None
        f=lambda y,j: (y*s.u,sum(s.leap(t,*q) for q in j)*s.u,sum(s.leap(t,q[0],q[1],24) for q in j)); return {'L':f(yl,jl),'R':f(yr,jr)}
    def chop(s,t):   # шаг вперёд и удар правой сверху
        T=(0,.32,.46,.56,.72,1); k=lambda *v: key(t,T,v); al,ar=(*s.al,0)[:5],(*s.ar,0)[:5]
        return s.pose('attack',t,dict(Hips=(k(0,-6,8,16,13,0),0,k(0,-12,8,12,9,0)),Spine=(k(0,-6,8,14,12,0),0,k(0,-10,6,9,6,0)),Chest=(k(0,-8,10,16,13,0),0,k(0,-16,10,14,10,0)),Neck=k(0,2,-6,-8,-6,0),Head=(k(0,4,-14,-24,-20,0),0,k(0,22,-14,-18,-12,0))),
            (k(al[0],50,-10,-30,-24,al[0]),k(al[1],26,34,36,28,al[1]),k(al[2],40,30,30,34,al[2]),al[3],al[4]),(k(ar[0],168,120,46,42,ar[0]),k(ar[1],16,6,0,2,ar[1]),k(ar[2],56,20,12,16,ar[2]),k(ar[3],-10,-20,-10,-6,ar[3]),k(ar[4],10,4,-4,-3,ar[4])),
            (0,s.u*k(0,.12,-.3,-.45,-.42,0),s.u*k(0,.02,-.08,-.2,-.17,0)),s.feet(t,k(0,0,-.5,-.62,-.6,0),k(0,0,0,.05,.04,0),[(.28,.5,.22),(.75,.98,.14)],[]),J=k(2,6,26,22,12,2))
    def swipe(s,t):   # размах слева направо обеими
        T=(0,.32,.5,.62,.78,1); k=lambda *v: key(t,T,v); al,ar=(*s.al,0)[:5],(*s.ar,0)[:5]
        return s.pose('attack',t,dict(Hips=(k(0,2,8,10,6,0),0,k(0,-18,10,20,14,0)),Spine=(k(0,0,6,8,5,0),0,k(0,-14,8,16,10,0)),Chest=(k(0,-4,8,10,6,0),0,k(0,-24,12,28,18,0)),Head=(k(0,0,-10,-14,-8,0),0,k(0,36,-14,-34,-20,0))),
            (k(al[0],30,-20,-34,-20,al[0]),k(al[1],16,30,34,22,al[1]),k(al[2],40,30,24,30,al[2]),al[3],0),(k(ar[0],50,86,64,40,ar[0]),k(ar[1],78,30,-26,-8,ar[1]),k(ar[2],30,8,26,30,ar[2]),k(ar[3],-16,10,20,10,ar[3]),k(ar[4],6,2,0,0,ar[4])),
            (0,s.u*k(0,.08,-.32,-.42,-.36,0),s.u*k(0,-.06,-.1,-.12,-.1,0)),s.feet(t,k(0,0,0,.04,.03,0),k(0,0,-.55,-.6,-.58,0),[],[(.28,.5,.2),(.78,.99,.14)]),J=k(2,6,24,20,10,2))
    attack=chop
    def cast(s,t):   # собрал силу у груди и вытолкнул вперёд
        k=lambda *v: key(t,(0,.32,.46,.74,1),v); w=S_(t*9)*2*st(.42,.5,t)*st(.8,.7,t); al,ar=(*s.al,0)[:5],(*s.ar,0)[:5]; h=lambda a: (k(a[0],24,86,82,a[0])+w,k(a[1],4,10,12,a[1]),k(a[2],108,8,12,a[2]),k(a[3],10,44,40,a[3]),k(a[4],6,2,2,a[4]))
        return s.pose('cast',t,dict(Hips=k(0,-5,8,7,0),Spine=k(0,-5,6,5,0),Chest=k(0,-8,9,7,0),Neck=k(0,4,-4,-3,0),Head=(k(0,6,-14,-12,0),0,w)),h(al),h(ar),(0,s.u*k(0,.12,-.22,-.2,0),s.u*k(0,-.1,-.08,-.08,0)),s.feet(t,k(0,0,-.35,-.35,0),k(0,.05,.1,.1,0),[(.3,.46,.14),(.8,.98,.1)],[]),J=k(2,4,28,24,2))
    def buff(s,t):   # раскинул руки и воззвал к небу
        k=lambda *v: key(t,(0,.3,.72,1),v); w=S_(t*8)*st(.25,.35,t)*st(.85,.7,t); al,ar=(*s.al,0)[:5],(*s.ar,0)[:5]; h=lambda a: (k(a[0],56,62,a[0])+3*w,k(a[1],84,88,a[1]),k(a[2],40,34,a[2]),k(a[3],-16,-16,a[3]),k(a[4],12,12,a[4]))
        return s.pose('buff',t,dict(Hips=k(0,-5,-5,0),Spine=k(0,-6,-6,0),Chest=(k(0,-10,-11,0),2*w,0),Neck=k(0,-8,-8,0),Head=(k(0,-18,-20,0),3*w,3*w)),h(al),h(ar),(0,0,s.u*k(0,.08,.09,0)+(s.o['fly']>0)*s.u*k(0,.5,.55,0)),J=k(2,28,30,2))
    def ult(s,t):   # присел, взлетел и обрушился обеими руками
        T=(0,.2,.42,.52,.58,.76,1); k=lambda *v: key(t,T,v); g=s.o['hop']; al,ar=(*s.al,0)[:5],(*s.ar,0)[:5]; h=lambda a: (k(a[0],-26,166,110,50,46,a[0]),k(a[1],22,6,2,0,2,a[1]),k(a[2],50,46,18,14,18,a[2]),k(a[3],6,-8,-16,-8,-4,a[3]),k(a[4],-2,14,4,-4,-3,a[4])); z=.06*S_(t*9)*st(.58,.6,t)*st(.8,.62,t)
        return s.pose('ult',t,dict(Hips=k(0,14,-10,12,20,17,0),Spine=k(0,10,-10,14,18,15,0),Chest=k(0,8,-12,14,18,15,0),Neck=k(0,-6,2,-8,-10,-8,0),Head=k(0,-14,10,-20,-28,-22,0)),h(al),h(ar),(0,s.u*k(0,.08,-.3,-.7,-.8,-.75,0),s.u*(k(0,-.36,1.1*g,.3*g,-.34,-.3,0)+z)),
            s.feet(t,k(0,0,-.5,-.9,-1.0,-.96,0),k(0,0,-.15,-.35,-.4,-.38,0),[(.23,.56,1.15*g),(.8,.99,.18)],[(.24,.57,1.05*g),(.82,1.,.15)]),J=k(2,6,34,38,26,14,2))
    def hit(s,t):
        k=lambda *v: key(t,(0,.2,.5,1),v); al,ar=(*s.al,0)[:5],(*s.ar,0)[:5]
        return s.pose('hit',t,dict(Hips=(k(0,-12,-4,0),0,k(0,9,3,0)),Spine=(k(0,-9,-2,0),0,k(0,7,2,0)),Chest=(k(0,-12,-2,0),k(0,-6,-2,0),k(0,12,4,0)),Neck=k(0,-8,2,0),Head=(k(0,-14,8,0),k(0,-10,4,0),k(0,16,-6,0))),(k(al[0],44,20,al[0]),k(al[1],46,18,al[1]),k(al[2],64,44,al[2]),al[3],k(al[4],8,3,al[4])),(k(ar[0],-16,4,ar[0]),k(ar[1],40,18,ar[1]),k(ar[2],44,34,ar[2]),ar[3],k(ar[4],8,3,ar[4])),
            (0,s.u*k(0,.3,.18,0),s.u*k(0,-.04,-.08,0)),s.feet(t,k(0,.12,.1,0),k(0,.42,.3,0),[],[(0,.24,.16),(.55,.95,.12)]),J=k(2,28,10,2))
    def faint(s,t):   # зашатался и рухнул на спину
        o=s.o; T=(0,.2,.42,.58,.7,.84,1); k=lambda *v: key(t,T,v); a=lambda q,d: (k(q[0],46,86,24,-6,-10,-10),k(q[1],40,56,58,54+d,56+d,56+d),k(q[2],40,30,6,0,-4,-4),k(q[3],0,0,0,0,0,0),0); al,ar=(*s.al,0)[:5],(*s.ar,0)[:5]
        p=s.o['pose']; z=o['lie']-s.hz+(o['drop'] if not o['fly'] else -o['fly']); d=s.u*.6
        f={'L':(s.u*k(0,.1,.05,-.1,-.2,-.25,-.25),s.u*k(0,0,.15,.55,.2,0,0),k(0,0,-16,-60,-58,-62,-62)),'R':(s.u*k(0,0,0,-.15,-.02,.02,.02),s.u*k(0,.08,.08,.42,.12,0,0),k(0,10,-10,-50,-34,-32,-32))}
        if o['fly']: q=st(0,.45,t); h=o['fly']*(1-q); f={n:(v[0],v[1]+h+.16*s.u*(1-q),v[2]+20*(1-q)) for n,v in f.items()}
        return s.pose('faint',t,dict(Hips=(k(0,-10,-36,-92-p['Hips'],-88-p['Hips'],-90-p['Hips'],-90-p['Hips']),k(0,5,2,0,0,0,0),0),Spine=k(0,-8,-8,-p['Spine'],-2-p['Spine'],-2-p['Spine'],-2-p['Spine']),Chest=k(0,-10,-4,-p['Chest'],-3-p['Chest'],-3-p['Chest'],-3-p['Chest']),Neck=k(0,-6,12,2,6,5,5),Head=(k(0,-8,14,2-p['Head'],8-p['Head'],4-p['Head'],4-p['Head']),k(0,8,-6,10,18,20,20),k(0,10,-8,6,10,12,12))),
            a(al,4),a(ar,-6),(0,k(0,.06,.3,1,1,1,1)*d,z*k(0,.04,.3,1.02,.95,1,1)),f,J=k(2,18,26,28,14,16,16))
    def anims(s,idle=2.8):
        o=s.o; a=o['at']; s.SPEED={'Walk':5. if o['fly'] else o['S']/(o['D']*o['T']),'Run':14. if o['fly'] else o['RS']/(o['RD']*o['RT'])}
        return {'Idle':(idle,s.idle),'Walk':(o['T'],s.walk),'Run':(o['RT'],s.run),'Attack':(a[0],s.attack),'Hit':(.5,s.hit),'Faint':(1.5,s.faint),'Cast':(a[1],s.cast),'Buff':(a[2],s.buff),'Ultimate':(a[3],s.ult)}
