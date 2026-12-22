from sdf import *
ph=np.radians(np.linspace(-255,95,11)); k=np.linspace(0,1,11); RR=2.05-.6*k
CP=[(RR[i]*cos(ph[i]),.75+RR[i]*sin(ph[i]),(.05+.6*min(1,k[i]*1.25)**.8)*.93+max(0,k[i]-.72)*1.5,.05+.6*min(1,k[i]*1.25)**.8) for i in range(11)]
CP+=[(-.8,1.55,1.5,.68),(-.72,.85,2.05,.7),(-.25,.5,2.75,.72),(0,.35,3.45,.68),(0,.02,4.1,.58),(0,-.5,4.72,.5),(0,-1.1,5.08,.46)]
PT=spline(CP,60); LEN=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(PT[:,:3],axis=0),axis=1))])
def tube(p):
    d=np.full(p.shape[:-1],9.)
    for a,b in zip(PT,PT[1:]): d=np.minimum(d,cone(p,a[:3],b[:3],a[3],b[3]))
    return d
TN=np.gradient(PT[:,:3],axis=0); TN/=np.linalg.norm(TN,axis=1,keepdims=True); _w=st(1.6,2.6,PT[:,2])[:,None]; RF=A(0,0,1)*(1-_w)+A(0,1,.25)*_w
DN=RF-TN*(RF*TN).sum(1,keepdims=True); DN/=np.linalg.norm(DN,axis=1,keepdims=True)   # куда смотрит спина
O=A(0,-1.25,5.1); HS=1.2
def hd(p): return (p-O)/HS+O
def mouth(p): return np.maximum(blade(p,(0,-1.62,4.84),(0,-3.0,4.5),.6,.13,(0,.25,1),.6),np.abs(p[...,0])-.7)
def head(p):
    h=ell(p,(0,-1.4,5.16),(.52,.68,.42)); h=su(h,ell(p,(.32,-1.45,4.95),(.26,.42,.27)),.12)
    h=su(h,cone(p,(0,-1.75,5.1),(0,-2.55,4.95),.4,.27),.15); h=su(h,cone(p,(.17,-2.0,4.98),(.15,-2.55,4.86),.22,.17),.07); h=su(h,cone(p,(0,-1.55,4.8),(0,-2.42,4.4),.32,.18),.1)
    h=su(h,cone(p,(.12,-2.05,5.36),(.46,-1.5,5.5),.09,.11),.1); h=su(h,ell(p,(.13,-2.68,5.12),(.09,.12,.08)),.05)
    h=ss(h,mouth(p),.03); return ss(h,ell(p,(.36,-1.9,5.19),(.12,.17,.075),(0,-20,0)),.05)
def body(p0): return np.maximum(su(tube(p0),head(hd(sym(p0)))*HS,.14),-p0[...,2])
FR=[((.42,-1.1,4.98),[(1.05,-.45,6.3),(1.55,-.25,6.0),(1.85,-.1,5.45),(1.8,-.05,4.85),(1.4,-.15,4.35)]),((.5,.3,3.3),[(1.75,.75,4.3),(2.2,1.0,3.75),(2.3,1.15,3.1),(1.95,1.1,2.5),(1.35,.95,2.2)])]
DI=list(range(30,58,3)); DT=[]
for i in DI:
    T=PT[min(i+1,59),:3]-PT[i-1,:3]; T/=np.linalg.norm(T); D=A(0,0,1)-T*T[2]; D/=np.linalg.norm(D); q=(i-30)/27.; DT.append((PT[i,:3]+D*PT[i,3]*.8,PT[i,:3]+D*(PT[i,3]+.35+.75*sin(3.1*(.15+.75*q)))-T*.45))
def fins(p0):
    p=sym(p0); d=np.full(p.shape[:-1],9.)
    for o,t in FR: d=np.minimum(d,fan(p,o,t))
    for (a,b),(c,e) in zip(DT,DT[1:]):
        m=(b+e)/2*.72+(a+c)/2*.28; d=su(d,cone(p0,a,b,.07,.02),.03); d=su(d,np.minimum(np.minimum(tri(p0,a,b,m,.045),tri(p0,a,m,c,.045)),tri(p0,c,m,e,.045)),.03)
    return su(d,cone(p0,DT[-1][0],DT[-1][1],.07,.02),.03)
def bone(p0):
    p=hd(sym(p0)); d=chain(p,[(.3,-1.25,5.42,.13),(.46,-.75,5.75,.1),(.56,-.2,5.85,.065),(.6,.3,6.1,.015)],.05)
    d=np.minimum(d,chain(p,[(.44,-1.25,5.22,.09),(.68,-.85,5.38,.06),(.85,-.4,5.62,.012)],.04)); d=np.minimum(d,chain(p,[(.42,-1.4,4.72,.075),(.62,-1.1,4.5,.05),(.72,-.75,4.42,.01)],.04))
    for a,b,r in [((.2,-2.55,4.84),(.21,-2.62,4.52),.055),((.27,-2.3,4.86),(.28,-2.33,4.68),.04),((.31,-2.08,4.88),(.32,-2.1,4.74),.035),((.14,-2.44,4.45),(.15,-2.52,4.72),.045),((.22,-2.15,4.54),(.23,-2.18,4.7),.032)]: d=np.minimum(d,cone(p,a,b,r,.008))
    return d*HS
def eyes(p0): return ell(hd(sym(p0)),(.37,-1.88,5.18),(.075,.15,.058),(0,-20,0))*HS
GL=C(120,255,236)
def cbody(p0):
    c,N,ao,cv=paintbase(body,p0,C(30,112,134),C(44,150,160),C(20,64,96),C(150,230,220),C(10,30,54),(2,2,2),.2)
    best=np.full(p0.shape[:-1],9.); S=best.copy(); th=best.copy(); rad=best.copy()
    for i in range(59):
        a,b=PT[i,:3],PT[i+1,:3]; T=b-a; L=np.linalg.norm(T); T/=L; q=p0-a; t=np.clip(q@T,0,L); m=q-t[...,None]*T; r=np.linalg.norm(m,axis=-1); R0=PT[i,3]+(PT[i+1,3]-PT[i,3])*t/L; e=r-R0
        D=DN[i]+(DN[i+1]-DN[i])*(t/L)[...,None]; X=np.cross(T,D); w=e<best; best=np.where(w,e,best); S=np.where(w,LEN[i]+t,S); th=np.where(w,np.arctan2((m*X).sum(-1),(m*D).sum(-1)),th); rad=np.where(w,R0,rad)
    onb=1-st(.05,.14,best); belly=st(2.02,2.12,np.abs(th))*onb
    row=S/.2; n=np.maximum(6,2*np.round(np.interp(S,LEN,np.maximum.accumulate(PT[:,3]))*9)); sc=np.zeros_like(S)
    fr=9.*np.ones_like(S)                                   # чешуя рядами со сдвигом, кончиком к хвосту
    for k in (1,0):
        j=np.floor(row)+k; u=(th/(2*np.pi)*n+.5*(j%2))%1-.5; v=j-row; dd=np.hypot(u*1.9,v); take=(dd<1)&(fr>8); fr=np.where(take,dd,fr)
    fr=np.clip(fr,0,1); m=onb*(1-belly)
    c=c*(1+m*(.22*(1-fr)-.45*st(.72,.98,fr)))[...,None]; c=mix(c,C(120,214,206),m*st(.45,.7,fr)*(1-st(.7,.85,fr))*.35)
    c=mix(c,C(14,58,92),m*st(1.0,.2,np.abs(th))*.55)
    sb=(S/.3)%1; c=mix(c,C(212,226,190)*(.62+.38*ao)[...,None],belly*.92); c=mix(c,C(92,130,122),belly*(1-st(.0,.13,sb))*.85)
    k=((S+.2)/.62)%1-.5; q=np.hypot(k*.62,(np.abs(th)-1.5)*rad); on=onb*st(1.6,2.6,S); c=mix(c,C(30,190,190),np.exp(-(q/.17)**2)*on*.8); c=mix(c,GL,on*np.maximum(1-st(.045,.07,q),(1-st(.012,.03,np.abs(q-.125)))))
    h=hd(sym(p0)); y=h[...,1]
    c=mix(c,C(200,222,196),inside(ell(h,(0,-2.0,4.36),(.4,.9,.2)),.06)*.8); c=mix(c,C(12,48,80),inside(ell(h,(0,-1.7,5.55),(.26,1.1,.22)),.08)*.7)
    c=mix(c,C(120,30,66),inside(np.where(y<-1.55,mouth(h)-.012,9),.02)); c=mix(c,C(8,22,40),inside(ell(h,(.37,-1.89,5.18),(.12,.235,.105),(0,-20,0)),.025)*.92)
    lin=np.abs(h[...,2]-(5.0-.1*(y+1.5)))*1.; c=mix(c,GL,inside(np.where((y>-1.75)&(y<-1.1)&(h[...,0]>.3),lin-.012,9),.012)*.9)
    return mix(c,C(6,20,34),inside(ell(h,(.13,-2.77,5.14),(.045,.05,.035)),.012))
def cfins(p0):
    p=sym(p0); t=np.full(p.shape[:-1],9.); D=t.copy(); rb=np.full(p.shape[:-1],9.)
    for o,T in FR:
        L=max(np.linalg.norm(A(*q)-A(*o)) for q in T); d=fan(p,o,T); w=d<D; t=np.where(w,np.linalg.norm(p-A(*o),axis=-1)/L,t); D=np.minimum(D,d)
        for q in T: rb=np.minimum(rb,cone(p,o,q,.05,.02))
    for a,b in DT: rb=np.minimum(rb,cone(p0,a,b,.05,.02))
    for a,b in DT: d=cone(p0,a,b,.32,.32); w=d<D-.2; t=np.where(w,np.clip((p0-a)@(b-a)/((b-a)@(b-a)),0,1),t); D=np.where(w,d,D)
    t=np.clip(t+.12*(noise(p*5,2)-.5),0,1); c=mix(np.broadcast_to(C(16,72,120),p.shape).copy(),C(28,170,190),st(.1,.65,t)); c=mix(c,C(140,255,232),st(.65,1,t)*.85); return mix(c,C(10,60,96),(1-st(.0,.035,rb))*.6)
def cbone(p0): h=hd(sym(p0)); t=st(-1.2,.2,h[...,1]); c=mix(np.broadcast_to(C(228,220,196),p0.shape).copy(),C(120,196,190),t*.8); return c*(.82+.3*noise(p0*A(14,5,14),2))[...,None]
def ceyes(p0): return mix(np.broadcast_to(C(90,255,225),p0.shape).copy(),C(240,255,250),1-st(.02,.09,np.linalg.norm(hd(sym(p0))-A(.42,-1.9,5.19),axis=-1)))
PARTS=[('Body',body,(-2.5,-3.4,-.1),(2.5,3.0,6.1),.05,12500,False,1024,cbody,.35,0),('Fins',fins,(-2.5,-1.4,1.3),(2.5,3.0,6.6),.042,4200,False,512,cfins,.35,.35),
 ('Bone',bone,(-1.3,-3.1,4.1),(1.3,.9,6.5),.026,1600,False,256,cbone,.45,0),('Eyes',eyes,(-.7,-2.4,4.8),(.7,-1.6,5.4),.013,240,False,64,ceyes,.3,1.)]
