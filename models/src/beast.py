# Второе поколение движений четвероногих: движение не замирает на ключах, голова и шея запаздывают за телом, лопатки ходят,
# хвост, уши и языки пламени живут своей инерцией (пружины считаются по всему ролику, у повторяющихся движений до повторения)
from rigkit import *
import rigkit
from scipy.ndimage import gaussian_filter1d,maximum_filter1d
def flow(t,T,V,s0=0.,s1=0.):   # плавно ЧЕРЕЗ ключи: скорость обнуляется только там, где движение разворачивается
    T=np.asarray(T,float); V=np.asarray(V,float); h=np.diff(T); d=np.diff(V)/h; m=np.zeros(len(T)); m[0],m[-1]=s0,s1
    for i in range(1,len(T)-1):
        if d[i-1]*d[i]>0: a,b=2*h[i]+h[i-1],h[i]+2*h[i-1]; m[i]=(a+b)/(a/d[i-1]+b/d[i])
    i=max(0,min(len(T)-2,int(np.searchsorted(T,t,side='right'))-1)); q=np.clip((t-T[i])/h[i],0,1); q2,q3=q*q,q**3
    return V[i]*(2*q3-3*q2+1)+m[i]*h[i]*(q3-2*q2+q)+V[i+1]*(3*q2-2*q3)+m[i+1]*h[i]*(q3-q2)
rigkit.key=key=flow
V3=lambda v: A(*(*np.atleast_1d(v),0,0)[:3])
def turn(a,b):   # поворот, переводящий направление a в b
    a,b=a/np.linalg.norm(a),b/np.linalg.norm(b); v=np.cross(a,b); c=a@b; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c+1e-9)
LOOP=('Idle','Walk','Run')
def _clip(k): s,m=_job; sec,f=m[k]; N=round(sec*FPS); g=s.play(k,sec,f); return [g(i/N) for i in range(N+1)]
class Beast(Quad):
    """scap: верх лопатки (x>0); spring: {начало имени кости: (частота Гц, затухание, снос ветром, дрожь)}; soft: {кость: (частота, затухание)} запаздывание тела;
    stretch: языки пламени, которые ещё и вытягиваются; stand: как стоят лапы в покое."""
    def __init__(s,bones,F,B,sole,rad,cutz,fy,by,lowz,scap=None,spring={},soft={},stretch=(),stand={},low=0.,**o):
        super().__init__(bones,F,B,sole,rad,cutz,fy,by,lowz,**o); s.spring,s.soft,s.stretch,s.stand,s.low=spring,soft,stretch,stand,low
        if scap:
            R={}
            for n,b in s.BONES.items():
                if n[:3]=='FUp': q=n[-1]; x=1 if q=='L' else -1; R['Scap'+q]=('Chest',(scap[0]*x,*scap[1:]),b[1]); b=('Scap'+q,)+b[1:]
                R[n]=b
            s.BONES=R; s.names=list(R)
        s.FALL=tuple(n for n in s.names if n[:4]=='Scap' or n in stretch)
    def solve(s,loc,mv,feet,shift={}): return loc,A(*mv),feet,shift      # старые движения отдают позу сюда, а считается она в fk
    def fk(s,loc,mv,feet,shift):
        D={}; P={}; B=s.BONES; s.need=0.
        for n,(par,h,t) in B.items():
            if n in D: continue
            D[n]=(D[par] if par else np.eye(3))@rot(loc.get(n,0)); P[n]=P[par]+D[par]@(A(*h)-A(*B[par][1])) if par else A(*h)+mv
            if n in shift: P[n]=P[n]+shift[n]
            if n[1:-1]!='Up': continue
            k,q=n[0],n[-1]; J=[A(*j) for j in s.LEG[k+q]]; dy,dz,foot,paw=feet.get(k+q,(0,0,0,0)); R=rx(paw)
            dz=max(dz,max(-(y*R[2,1]+z*R[2,2]) for y,z in s.sole[k])-J[3][2])
            wr=J[3]+A(0,dy,dz)+rx(foot)@(J[2]-J[3]); hip=P[n]; v=wr-hip; l1,l2=[np.linalg.norm((J[i+1]-J[i])[1:]) for i in (0,1)]
            m0=max(.3*(l1+l2),1.08*abs(l1-l2))      # ближе к бедру нога не складывается, иначе она проворачивается: сустав уходит вниз, а у земли в сторону
            if v[1]**2+v[2]**2<m0*m0:
                v[2]=min(v[2],max(-np.sqrt(m0*m0-v[1]**2),J[2][2]-hip[2]))
                if v[1]**2+v[2]**2<m0*m0-1e-6: v[1]=(-1 if k=='F' else 1)*np.sqrt(max(m0*m0-v[2]**2,0))
                wr=hip+v
            L=np.linalg.norm(v[1:]); m=min(L,(l1+l2)*.998); b=np.arccos(np.clip((l1*l1+m*m-l2*l2)/(2*l1*m),-1,1)); u=ang(v)+(b if k=='F' else -b)
            kn=hip+A(0,cos(u),sin(u))*l1; far=((l1+l2)*.998)**2-v[1]**2
            if dz<.03 and paw<5: s.need=max(s.need,-v[2]-np.sqrt(max(far,0)))      # опорная лапа не дотянулась: таз надо опустить
            D[n]=rx(np.degrees(u-ang(J[1]-J[0]))); D[k+'Low'+q]=rx(np.degrees(ang(wr-kn)-ang(J[2]-J[1]))); D[k+'Foot'+q]=rx(foot); D[k+'Paw'+q]=R
            for a,b_,c in (('Low','Up',0),('Foot','Low',1),('Paw','Foot',2)): P[k+a+q]=P[k+b_+q]+D[k+b_+q]@(J[c+1]-J[c])
        return D,P
    def play(s,kind,sec,f):   # весь ролик сразу: сперва поза по ключам, потом запаздывание, потом пружины
        HZ=s.o.get('HZ',120); N=round(sec*FPS); sub=HZ//FPS; M=N*sub; loop=kind in LOOP; B=s.BONES; dt=1/HZ; tau=2*np.pi
        raw=[f(i/M) for i in range(M+1)]; X={n:np.array([V3(r[0].get(n,0)) for r in raw]) for n in s.names}; X.update({n:np.array([r[0][n] for r in raw],float) for n in getattr(s,'chan',())})
        if kind not in('Walk','Run'):
            for r in raw:
                for q,(y,z) in s.stand.items(): a=r[2].get(q,(0,0,0,0)); r[2][q]=(a[0]+y,a[1]+z,*a[2:])
                r[1][2]-=s.low
        warm=max(1,int(np.ceil(3/sec))) if loop else 0; seq=[i%M for i in range(warm*M)]+list(range(M+1)); w0=len(seq)-(M+1)
        for n,(hz,ze) in s.soft.items():      # тело: система второго порядка, даёт запаздывание и лёгкий перелёт
            if n not in X: continue
            w=tau*hz; x=X[n][0].copy(); v=0*x; out=np.zeros_like(X[n]); prev=X[n][0]
            for j,i in enumerate(seq):
                g=X[n][i]; gv=(g-prev)/dt; prev=g; v=v+dt*(w*w*(g-x)-2*ze*w*(v-.6*gv)); x=x+dt*v
                if j>=w0: out[j-w0]=x
            X[n]=out
        dn=np.zeros(M+1)      # где опорная лапа не достаёт до земли, таз опускается: заранее и плавно, а не рывком
        for i,r in enumerate(raw):
            loc={n:x[i] for n,x in X.items()}; mv=r[1].copy()
            for _ in range(4):
                s.fk(loc,mv,r[2],r[3])
                if s.need<.005: break
                dn[i]+=s.need*1.05; mv[2]=r[1][2]-dn[i]
        if dn.max()>0:
            md='wrap' if loop else 'nearest'; k=round(.05*HZ); y=dn[:M] if loop else dn; y=gaussian_filter1d(maximum_filter1d(y,2*k+1,mode=md),k*.5,mode=md); dn=np.r_[y,y[0]] if loop else y*np.clip(np.minimum(np.arange(M+1),M-np.arange(M+1)*(kind!='Faint'))/k,0,1)
            for i,r in enumerate(raw): raw[i]=(r[0],r[1]-A(0,0,dn[i]),r[2],r[3])
            print(kind,'таз опущен до',round(float(dn.max()),2))
        G=getattr(s,'guard',None)      # опорные точки тела: что уходит под землю, поднимает всё тело; у обморока тело ещё и ложится ровно на землю
        if G and not loop:
            up=np.zeros(M+1)
            for i in range(0,M+1,2):
                r=raw[i]; loc={n:x[i] for n,x in X.items()}; D,P=s.fk(loc,r[1],r[2],r[3]); up[i]=up[min(M,i+1)]=max(0,-min(((p-A(*B[n][1]))@D[n][2]).min()+P[n][2] for n,p in G.items())-.02)
            if up.max()>.03:
                k=round(.045*HZ); up=gaussian_filter1d(maximum_filter1d(up,2*k+1,mode='nearest'),k*.6,mode='nearest'); print(kind,'тело поднято до',round(float(up.max()),2))
                for i,r in enumerate(raw): raw[i]=(r[0],r[1]+A(0,0,up[i]),r[2],r[3])
        ch=[(n,*next(p for k,p in s.spring.items() if n.startswith(k))) for n in s.names if any(n.startswith(k) for k in s.spring)]; st_={}; res=[None]*(N+1); sp=getattr(s,'SPEED',{}).get(kind,0)
        rng=np.random.RandomState(3); ph=rng.random((len(ch),3,4)); cyc=lambda hz: max(1,round(hz*sec)) if loop else hz*sec     # дрожь тоже обязана повторяться
        noise=lambda c,a,t: sum(sin(tau*(cyc(h)*t+ph[c,a,k]))*g for k,(h,g) in enumerate(((1.7,.5),(2.9,.35),(4.3,.25),(6.1,.15))))
        base={}; skin=getattr(s,'skin',{})
        def lift(n,y,p,Dt,T_):      # направление кости, при котором её настоящая поверхность (шипы, перепонка), а не ось, лежит на земле
            y=y/np.linalg.norm(y); L=np.linalg.norm(A(*B[n][2])-A(*B[n][1]))
            for _ in range(3):
                q=skin[n]@(turn(Dt@T_,y)@Dt).T; m=q[:,2].argmin(); low=q[m,2]+p[2]
                if low>-.02: break
                y=y-A(0,0,low/L*min(3,L/max(.2*L,np.hypot(*q[m,:2])))); y/=np.linalg.norm(y)
            return y
        for j,i in enumerate(seq):
            t=i/M; r=raw[i]; loc={n:x[i] for n,x in X.items()}; sh=dict(r[3])
            if loop and i in base: D,P=base[i]; D,P=dict(D),dict(P)
            else:
                D,P=s.fk(loc,r[1],r[2],sh)
                if loop: base[i]=(D,P); D,P=dict(D),dict(P)
            for c,(n,hz,ze,wind,sha) in enumerate(ch):
                par,h,tl=B[n]; u=A(*tl)-A(*h); L=np.linalg.norm(u); p=P[par]+D[par]@(A(*h)-A(*B[par][1])); Dt=D[par]@rot(loc[n]); tip=p+Dt@u; w=tau*hz
                if n in skin: tip=p+lift(n,tip-p,p,Dt,u/L)*L
                if n not in st_: st_[n]=[tip.copy(),np.zeros(3),p]
                x,v,p0=st_[n]; pv=(p-p0)/dt if j else np.zeros(3); F=A(noise(c,0,t)*.8,wind*sp+noise(c,1,t)*.5*(1+.05*sp),noise(c,2,t)*.7)*A(sha,1 if wind else sha,sha) if sha or wind else 0
                v=v+dt*(w*w*(tip+(F*L if sha or wind else 0)-x)-2*ze*w*(v-(.35 if wind else .8)*pv)); x=x+dt*v
                fl=G and {'Tail':s.o.get('tailr',.16),'Wing':.2,'Cape':s.o.get('capr',.1),'Coat':s.o.get('capr',.1)}.get(n[:4],.1)      # хвост, крылья и плащ ложатся на землю, а не проваливаются
                if fl and x[2]<fl: x[2]=fl; v[2]=max(0,v[2])
                y=x-p; y=y/np.linalg.norm(y); T_=Dt@(u/L)
                if y@T_<.34: a=y-T_*(y@T_); a/=np.linalg.norm(a)+1e-9; y=T_*.34+a*.94     # не дальше 70 градусов от своей позы
                x=p+y*L; D[n]=turn(T_,y)@Dt; P[n]=p
                if n in skin:      # и сам хвост или крыло с разгона не пролетает сквозь пол
                    y=(lift(n,x-p,p,Dt,u/L)+(x-p)/L)/2; y/=np.linalg.norm(y)      # половина пути за шаг: без щелчка
                    if y@(x-p)/L<.99999: x=p+y*L; D[n]=turn(T_,y)@Dt; v[2]=max(0,v[2])
                st_[n]=[x,v,p]
                if n in s.stretch: sh[n]=y*L*(.13*noise(c,2,t)+.012*np.clip(v@y,-8,8)); P[n]=p+sh[n]
            if j>=w0 and i%sub==0: res[i//sub]=(D,r[1],{k:v for k,v in sh.items() if k in s.FALL})
        if loop: res[N]=res[0]
        return lambda t: res[int(round(t*N))]
    def film(s,moves,only=None):
        mv={k:v for k,v in moves.items() if not only or k in only}
        if s.o.get('HZ',120)==120: return {k:(sec,s.play(k,sec,f)) for k,(sec,f) in mv.items()}
        import multiprocessing as mp; global _job; _job=(s,mv); L=sorted(mv,key=lambda k:-mv[k][0])      # двуногие считаются дольше: ролики по процессам
        with mp.get_context('fork').Pool(min(4,len(L))) as p: R=dict(zip(L,p.map(_clip,L,chunksize=1)))
        return {k:(mv[k][0],(lambda t,r=R[k]: r[min(len(r)-1,int(round(t*(len(r)-1))))])) for k in mv}
    def weights(s,V,names,H,T):
        W=super().weights(V,names,H,T)
        for q,x in (('L',1),('R',-1)):
            if 'Scap'+q in names: W[:,names.index('Scap'+q)]*=st(.08,.3,V[:,0]*x)*st(2.75,3.05,V[:,2])
        return W/W.sum(1,keepdims=True)
    # ---- походка ----
    def tread(s,ph,k):   # шаг хищника: лапа отрывается носком, быстро проносится поджатой, тянется вперёд и мягко ложится
        o=s.o; ph%=1; f=k=='F'; S,D=o['S'],o['D']; a0=(18 if f else 16)*o['fold']; q=ph/D; v=S/D*(1-D)
        if q<1: return (-S/2+S*q,0,a0*st(.62,1,q)**1.5,o['toe']*1.25*st(.7,1,q)**1.4)
        q=(ph-D)/(1-D); l=(o['lf'] if f else o['lb'])
        return (flow(q,(0,.12,.5,.86,1),(S/2,S/2+.13,-.05*S,-S/2-.12,-S/2),v,v),flow(q,(0,.38,.75,1),(0,l,l*.42,0),l*2.4,-.05),flow(q,(0,.32,.7,1),(a0,(78 if f else 46)*o['fold'],(20 if f else 14)*o['fold'],0)),flow(q,(0,.2,.45,.82,1),(o['toe']*1.25,o['toe']*2.3,o['toe']*1.7,-o['toe']*.55,0)))
    def walk(s,t):
        c=lambda p,k=1: cos(2*np.pi*k*(t-p)); D=s.o['D']; h=D/2; mid=dict(BL=h,FL=.25+h,BR=.5+h,FR=.75+h); feet={k+q:s.tread(t-p,k) for k,q,p in (('B','L',0),('F','L',.25),('B','R',.5),('F','R',.75))}
        hy=-5*c(0); cy=-5.5*c(.25); hr=3.5*c(mid['BL']); cr=3.5*c(mid['FL']); sway=.085*c(mid['BL']); sc={'Scap'+q:A(0,0,.10*c(mid['F'+q])+.03) for q in 'LR'}
        return s.solve(dict(Hips=(1.5*c(.1,2),hr,hy),Spine=(-1.2*c(.2,2),(cr-hr)*.5,(cy-hy)*.5),Chest=(2+1.5*c(.3,2),(cr-hr)*.5,(cy-hy)*.5),Neck=(15+3*c(.32,2),-cr*.6,-cy*.6),Head=(-13-2.4*c(.36,2),-cr*.4,-cy*.5+2*c(.6)),Jaw=5+2.5*c(.4,2),
            Tail1=(-6+2*c(.2,2),0,-hy*1.6),Tail2=(-3,0,-hy*1.2),Tail3=(2,0,-hy),Tail4=(4,0,-hy),Tail5=(5,0,-hy),ScapL=(9*c(mid['FL']-h*.9),0,0),ScapR=(9*c(mid['FR']-h*.9),0,0),**s.ears(6+3*c(.3,2))),A(sway,.03*c(.1,2),-s.o['drop']-.055*c(.02,2)),feet,sc)
    def bound(s,ph,k,mid):   # галоп: толчок, лапа улетает назад, поджимается под тело и выбрасывается далеко вперёд
        o=s.o; ph%=1; f=k=='F'; S,D,F,G=o['RS'],o['RD'],o['fold'],o['toe']/20; v=S/D*(1-D)
        if ph<D: q=ph/D; return (mid-S/2+S*q,0,30*F*st(.45,1,q)**1.4,34*G*st(.5,1,q)**1.3)
        q=(ph-D)/(1-D); l=o['rf'] if f else o['rb']
        return (mid+flow(q,(0,.14,.42,.8,1),(S/2,S/2+(.42 if f else .4),(.25 if f else .1),-S/2-(.62 if f else .4),-S/2),v,v),flow(q,(0,.16,.42,.76,1),(0,l*.62,l,l*(.62 if f else .4),0),l*3,-l*1.6),
            flow(q,(0,.14,.42,.78,1),(30*F,(62 if f else 40)*F,(104 if f else 58)*F,(18 if f else 8)*F,0)),flow(q,(0,.14,.42,.76,1),(34*G,74*G,(84 if f else 46)*G,-6*G,0)))
    def run(s,t):
        o=s.o; c=lambda p,k=1: cos(2*np.pi*k*(t-p)); e=o['flex']; fx=(c(.93)+.18*c(.93,2))*e; up=c(.34)*e; n=o['neck']
        feet={'BL':s.bound(t,'B',o['mb']),'BR':s.bound(t-.11,'B',o['mb']),'FL':s.bound(t-.47,'F',o['mf']),'FR':s.bound(t-.60,'F',o['mf'])}
        H,S,C=-13*fx-7*up,17*fx,8*fx; w=H+S+C; hd=.8*w      # голова держит горизонт: шея и череп гасят качание корпуса
        return s.solve(dict(Hips=(H,2.5*c(.05),3*c(.05)),Spine=(S,0,-2.5*c(.1)),Chest=(C,-3*c(.55),-3*c(.52)),Neck=(20*n-hd*.62,0,1.5*c(.6)),Head=(-15*n-hd*.38,0,1.5*c(.7)),Jaw=13+9*c(.42),
            Tail1=(-4-10*fx+6*c(.3),0,3*c(.1)),Tail2=(-2-6*fx,0,3*c(.2)),Tail3=(2-4*fx,0,4*c(.3)),Tail4=(5,0,4*c(.4)),Tail5=(6,0,4*c(.5)),ScapL=(13*c(.47-.04),0,0),ScapR=(13*c(.60-.04),0,0),**s.ears(-26-6*c(.3))),
            A(.03*c(.1),.13*c(.55),-o['rdrop']+o['hop']*(c(.90)*.75+.42*c(.41,2))),feet,{'ScapL':A(0,0,.07*c(.6)),'ScapR':A(0,0,.07*c(.73))})
