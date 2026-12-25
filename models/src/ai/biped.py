# biped.py: двуногие второго поколения. Ноги и руки считаются в пространстве (стопа стоит на месте, кисть идёт по дуге, оружие держит направление),
# остальное (запаздывание тела, пружины хвоста, плаща и крыльев, упор в землю) берётся из Beast.
from beast import *
from math import degrees,radians,atan2,sin,cos
def axr(a,d): a=a/np.linalg.norm(a); c,s=cos(radians(d)),sin(radians(d)); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); return np.eye(3)*c+s*K+(1-c)*np.outer(a,a)
def nrm(v): return v/(np.linalg.norm(v)+1e-12)
def frame(a,p): a=nrm(a); p=nrm(p-a*(p@a)); return np.stack([a,p,np.cross(a,p)],1)
def mix(P,Q,k):   # поворот между двумя
    if k<=0: return P
    if k>=1: return Q
    u,_,v=np.linalg.svd(P*(1-k)+Q*k); return u@v
def side(p,a): q=p-a*(p@a); return q
class Biped(Beast):
    """arm: {'L': [ключица, плечо, локоть, запястье, костяшки, кончики, основание и кончик большого пальца], 'R': ...}; leg: [таз, колено, пятка, подушечка, носок] левой ноги;
    weap: {'R': направление оружия в кисти}. Рука задаётся 13 числами: куда кисть от плеча (наружу, вперёд, вверх), вытянутость, локоть наружу, куда смотрит оружие (наружу, вперёд, вверх), сжатие пальцев, изгиб кисти, увод, разворот, насколько оружие слушается."""
    def __init__(s,bones,leg,arm,sole,dirs={},digi=False,spring={},soft={},**o):
        B=dict(bones); s.LEG={}; s.ARM={}; s.weap={q:nrm(A(*w)) for q,w in dirs.items()}; s.tips=o.get('tips',{}); s.digi=digi; s.pole={}; s.a0={}
        for q,m in (('L',1),('R',-1)):
            if q in arm:
                a=[A(*p) for p in arm[q]]; s.ARM[q]=a; T=lambda i: tuple(a[i])
                B['Clav'+q]=('Chest',T(0),T(1)); B['Arm'+q]=('Clav'+q,T(1),T(2)); B['Fore'+q]=('Arm'+q,T(2),T(3)); B['Hand'+q]=('Fore'+q,T(3),T(4)); B['Fing'+q]=('Hand'+q,T(4),tuple((a[4]+a[5])/2+(a[4]-a[3])*.0)); B['Tip'+q]=('Fing'+q,tuple((a[4]+a[5])/2),T(5))
                if len(a)>7: B['Thumb'+q]=('Hand'+q,T(6),T(7))
                d=a[3]-a[1]; R=np.linalg.norm(d); h=d/R; l=np.linalg.norm(a[2]-a[1])+np.linalg.norm(a[3]-a[2]); p=side(a[2]-a[1],h)
                if np.linalg.norm(p)<.06*l: p=side(s.elbow(m),h)
                s.pole[q]=nrm(p); e=nrm(side(s.elbow(m),h)); sw=degrees(atan2(np.cross(e,s.pole[q])@h,e@s.pole[q]))*m; w=s.weap.get(q,A(0,0,1)); s.a0[q]=A(h[0]*m,-h[1],h[2],min(R/l,.995),sw,w[0]*m,-w[1],w[2],0,0,0,0,0)
            if leg:
                J=[A(p[0]*m,p[1],p[2]) for p in leg]; s.LEG['B'+q]=J; T=lambda i: tuple(J[i])
                B['BUp'+q]=('Hips',T(0),T(1)); B['BLow'+q]=('BUp'+q,T(1),T(2)); B['BFoot'+q]=('BLow'+q,T(2),T(3)); B['BPaw'+q]=('BFoot'+q,T(3),T(4))
                h=nrm(J[2]-J[0]); p=side(J[1]-J[0],h); s.pole['B'+q]=nrm(p if np.linalg.norm(p)>.05*np.linalg.norm(J[2]-J[0]) else side(A(0,-1,0),h))
        s.BONES=B; s.names=list(B); s.sole=sole; s.o=o; s.spring,s.soft,s.stretch,s.stand,s.low=spring,soft,(),{},0.; s.chan=tuple('a'+q for q in s.ARM); s.FALL=()
        s.H0=s.LEG['BL'][0][2] if leg else o.get('u',3.)
    def elbow(s,m): return A(.35*m,.75,-.65)
    def ears(s,x): return {}
    def fk(s,loc,mv,feet,shift):
        D={}; P={}; B=s.BONES; s.need=0.
        for n,(par,h,t) in B.items():
            if n in D: continue
            q=n[-1]; m=1 if q=='L' else -1; P[n]=P[par]+D[par]@(A(*h)-A(*B[par][1])) if par else A(*h)+mv
            if n[:-1]=='Clav':
                a=loc['a'+q]; d=nrm(A(a[0],a[1],a[2])); D[n]=D[par]@rot(tuple(A(*(*np.atleast_1d(loc.get(n,0)),0,0)[:3])+A(0,-m*24*np.clip((d[2]+.35)/1.35,0,1),-m*15*d[1]*(1-abs(d[2])))))
            elif n[:-1]=='Arm': s.reach(q,m,loc['a'+q],D,P)
            elif n[:-1] in('Fing','Tip','Thumb'):
                g=loc['a'+q][8]; D[n]=D[par]@rot((0,m*({'Fing':52,'Tip':66}[n[:-1]]*g if n[:-1]!='Thumb' else -26*g),0))
            elif n[:-1]=='BUp': s.step(q,m,(*feet.get('B'+q,(0,0,0,0)),0,0,0,0)[:7],D,P)
            else: D[n]=(D[par] if par else np.eye(3))@rot(loc.get(n,0))
        return D,P
    def reach(s,q,m,a,D,P):
        J=s.ARM[q]; C=D['Chest']; S0=P['Arm'+q]; d=nrm(A(a[0]*m,-a[1],a[2])); l1,l2=np.linalg.norm(J[2]-J[1]),np.linalg.norm(J[3]-J[2]); R=np.clip(a[3],.2,.996)*(l1+l2); R=max(R,abs(l1-l2)*1.05); w0=C@d*R; fl=s.o.get('hr',.28)
        if S0[2]+w0[2]<fl: w0[2]=fl-S0[2]; R=np.clip(np.linalg.norm(w0),abs(l1-l2)*1.05,.996*(l1+l2)); d=C.T@nrm(w0)      # кисть не уходит под землю
        p=side(s.elbow(m),d); p=axr(d,m*a[4])@nrm(p); x=(l1*l1+R*R-l2*l2)/(2*R); h=np.sqrt(max(l1*l1-x*x,1e-9)); d,p=C@d,C@p; E=S0+d*x+p*h; W=S0+d*R; f=nrm(W-E); r=s.pole[q]
        D['Arm'+q]=frame(E-S0,p)@frame(J[2]-J[1],r).T; F=frame(W-E,p)@frame(J[3]-J[2],r).T; ax=nrm(J[3]-J[2]); H=axr(f,m*a[11])@F@axr(r,m*a[9])@axr(np.cross(ax,r),m*a[10])
        if q in s.weap and a[12]>0:      # оружие смотрит туда, куда сказано, но запястье дальше своего предела не гнётся
            c=H@s.weap[q]; w=C@nrm(A(a[5]*m,-a[6],a[7])); v=np.cross(c,w); g=degrees(atan2(np.linalg.norm(v),c@w)); H=axr(v+1e-9*f,min(g,s.o.get('wrist',95))*min(1,a[12]))@H
        for e,rad in s.tips.get(q,()):      # и оружие тоже: конец поднимается, кисть остаётся на месте
            g=H@e; le=np.linalg.norm(g); lo=W[2]+g[2]-rad
            if lo<0:      # отвесное оружие уходит вперёд, а не туда, куда его качнуло: иначе оно скачет с одной стороны на другую
                g=g/le; u=np.arcsin(np.clip((rad-W[2])/le,-1,1)); h=g[:2]+A(0,-.6)*st(0,.6,u-np.arcsin(np.clip(g[2],-1,1))); h=h/np.linalg.norm(h)*np.cos(u); g2=A(*h,np.sin(u)); v=np.cross(g,g2); H=axr(v+1e-9*f,degrees(atan2(np.linalg.norm(v),g@g2)))@H
        Q=H@F.T; tw=degrees(atan2(A(Q[2,1]-Q[1,2],Q[0,2]-Q[2,0],Q[1,0]-Q[0,1])@f,1+np.trace(Q)))*2; tw=(tw+180)%360-180; D['Fore'+q]=axr(f,.55*np.clip(tw,-150,150))@F; D['Hand'+q]=H; P['Fore'+q]=E; P['Hand'+q]=W
    def step(s,q,m,v,D,P):   # v: сдвиг стопы вперёд-назад и вверх, наклон стопы, наклон носка, вбок, разворот носком наружу, 1 = нога свободно висит от таза
        dy,dz,foot,paw,dx,yaw,free=v; J=s.LEG['B'+q]; H=P['BUp'+q]; Y=rz(yaw*m); Rp=Y@rx(paw); Rf=Y@rx(foot); hp=D['Hips']; r=s.pole['B'+q]; sl=s.sole[q]
        dz=max(dz,-(sl['toe']@Rp[2]).min()-J[3][2],-(sl['heel']@Rf[2]).min()-J[3][2] if len(sl['heel']) else -9)
        an=J[3]+A(dx*m,dy,dz)+Rf@(J[2]-J[3])
        if free>0: an=an*(1-free)+free*(H+hp@(J[2]-J[0]+A(dx*m,dy,v[1]))); Rf=mix(Rf,hp@rx(foot),free); Rp=mix(Rp,hp@rx(paw),free)
        if free>0:
            b=an+Rf@(J[3]-J[2]); lo=min((sl['toe']@Rp[2]).min()+b[2],((sl['heel']@Rf[2]).min()+b[2]) if len(sl['heel']) else 9)
            if lo<0: an=an-A(0,0,lo)
        w=an-H; l1,l2=np.linalg.norm(J[1]-J[0]),np.linalg.norm(J[2]-J[1]); L=np.linalg.norm(w); d=w/L; mx=(l1+l2)*.997
        if dz<.03 and paw<5 and free<=0: s.need=max(s.need,-w[2]-np.sqrt(max(mx*mx-w[0]**2-w[1]**2,0)))
        L=np.clip(L,abs(l1-l2)*1.05,mx); p=nrm(side(rz(yaw*m*.6)@hp@A(.10*m,-1,-.05),d)); x=(l1*l1+L*L-l2*l2)/(2*L); K=H+d*x+p*np.sqrt(max(l1*l1-x*x,1e-9)); an=H+d*L
        D['BUp'+q]=frame(K-H,p)@frame(J[1]-J[0],r).T; D['BLow'+q]=frame(an-K,p)@frame(J[2]-J[1],r).T; D['BFoot'+q]=Rf; D['BPaw'+q]=Rp; P['BLow'+q]=K; P['BFoot'+q]=an; P['BPaw'+q]=an+Rf@(J[3]-J[2])
def soles(P,J,digi,H,r=1.4):   # низ стопы относительно подушечки: носок и пятка отдельно
    o={}
    for q,m in (('L',1),('R',-1)):
        b=A(J[3][0]*m,J[3][1]); m_=(np.linalg.norm(P[:,:2]-b,axis=1)<r)&(P[:,2]<H*.12); X=P[m_]; z=X[:,2].min(); X=X[X[:,2]<z+.12]; X=X-A(b[0],b[1],J[3][2]); k=X[:,1]>.12*H; h=X[k] if not digi else X[:0]; t=X[~k] if not digi else X
        f=lambda X: X[np.unique(np.concatenate([[X[:,1].argmin(),X[:,1].argmax(),X[:,2].argmin()],np.linspace(0,len(X)-1,24).astype(int)]))] if len(X) else np.zeros((0,3))
        o[q]=dict(toe=f(t),heel=f(h))
    return o
