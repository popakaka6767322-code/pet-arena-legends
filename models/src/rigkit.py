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

def biped(B,SOLE):
    """Двуногий: туловище и руки по углам, ноги считаются так, чтобы ступня стояла где надо. SOLE: носок и пятка от щиколотки, feet: (вперёд-назад, выше, наклон ступни)."""
    gr=-SOLE[0][1]
    def solve(loc,mv,feet={}):
        D={}; P={}
        for n,(par,h,t) in B.items():
            if n in D: continue
            D[n]=(D[par] if par else np.eye(3))@rot(loc.get(n,0)); P[n]=P[par]+D[par]@(A(*h)-A(*B[par][1])) if par else A(*h)+mv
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
