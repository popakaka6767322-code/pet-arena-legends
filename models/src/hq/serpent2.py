# Морской змей: каждая чешуя вылеплена, пластины на брюхе, перепонки плавников с жилками, огни вдоль боков
from human import *
W1=old('serpent'); from serpent import PT,LEN,DN,HS,hd,FR,DT,mouth
def coords(p):   # место на теле: длина, угол вокруг, радиус, расстояние до поверхности
    best=np.full(len(p),9.); S_=best.copy(); th=best.copy(); rad=best.copy(); X_=np.zeros(p.shape)
    for i in range(59):
        a,b=PT[i,:3],PT[i+1,:3]; T=b-a; L=np.linalg.norm(T); T=T/L; q=p-a; t=np.clip(q@T,0,L); m=q-t[:,None]*T; r=np.linalg.norm(m,axis=1); R0=PT[i,3]+(PT[i+1,3]-PT[i,3])*t/L; e=r-R0; w=e<best
        D=DN[i]+(DN[i+1]-DN[i])*(t/L)[:,None]; X=np.cross(T,D); best=np.where(w,e,best); S_=np.where(w,LEN[i]+t,S_); th=np.where(w,np.arctan2((m*X).sum(1),(m*D).sum(1)),th); rad=np.where(w,R0,rad)
    return S_,th,rad,best
MX=np.maximum.accumulate(PT[:,3])
def hide_():   # чешуя рядами со сдвигом, кончиком к хвосту; снизу широкие пластины
    def shape(w):
        s,th,rad,best=coords(S.V); row=s/.17; n=np.maximum(6,2*np.round(np.interp(s,LEN,MX)*10.5)); fr=np.full(len(s),9.); u0=fr*0; v0=fr*0; id_=fr*0
        for k in (1,0): j=np.floor(row)+k; a=th/(2*np.pi)*n+.5*(j%2); u=(a%1)-.5; v=j-row; dd=np.hypot(u*1.9,v); t=(dd<1)&(fr>8); fr=np.where(t,dd,fr); u0=np.where(t,u,u0); v0=np.where(t,v,v0); id_=np.where(t,j*57+np.floor(a),id_)
        fr=np.clip(fr,0,1); onb=st(.16,.06,best); be=st(2.02,2.12,np.abs(th))*onb; sb=(s/.26)%1; sc=np.where(fr<1,(1-fr**3)*(.45+.55*v0)+.16*np.exp(-(u0/.07)**2),0); D=(1-be)*onb*.035*sc+be*.03*(1-(1-sb)**4)-be*.02*(sb<.06)
        rn=h3(np.stack([id_,id_*0,id_*0],-1),5); return D,dict(fr=fr,on=onb,be=be,sb=sb,v=v0,u=u0,rn=rn,s=s,th=th,rad=rad,sc=sc)
    def paint(c,x,cv):
        m=x['on']*(1-x['be']); k=(.52+.52*np.clip(x['sc'],0,1.1)+.26*(x['rn']-.5)); c=c*(1-m+m*k)[:,None]; c=c+(1-c)*(m*st(.45,.95,x['sc'])*.16)[:,None]; c=c*(1-x['be']*.45*st(.22,.0,x['sb']))[:,None]; return wear(c,cv,.6,.3),.34+.22*x['be']+.1*(x['rn']-.5),.15*m,0
    return shape,paint
def base(V):
    p=sym(V); s,th,rad,best=coords(V); onb=st(.16,.06,best); a=np.abs(th); c=mix(np.broadcast_to(C(22,132,150),V.shape).copy(),C(12,64,124),st(1.1,.2,a)); c=mix(c,C(40,190,176),st(1.2,2.0,a)*.7); be=st(2.02,2.12,a)*onb; c=mix(c,C(226,232,184),be*.95)
    b=.5+.5*np.sin(s*2.1); c=mix(c,C(10,48,104),st(.72,.95,b)*st(1.7,1.0,a)*onb*.65); h=hd(p); y=h[:,1]; k=st(.05,.2,best); c=mix(c,mix(np.broadcast_to(C(18,112,140),V.shape),C(12,58,112),st(5.1,5.45,h[:,2])),k)
    c=mix(c,C(214,226,186),inside(ell(h,(0,-2.0,4.36),(.4,.9,.2)),.06)*.85); return mix(c,C(150,30,70),inside(np.where(y<-1.55,mouth(h)-.012,9),.02))
def lights(V,c,r,m,e):   # огни вдоль боков и у щёк
    s,th,rad,best=coords(V); k=((s+.2)/.62)%1-.5; q=np.hypot(k*.62,(np.abs(th)-1.5)*rad); o=st(.10,.05,best)*st(1.6,2.6,s); g=o*np.maximum(st(.075,.05,q),st(.035,.015,np.abs(q-.13))); h=hd(sym(V)); l=np.where((h[:,1]>-1.75)&(h[:,1]<-1.1)&(h[:,0]>.3),np.abs(h[:,2]-(5.0-.1*(h[:,1]+1.5))),9); g=np.maximum(g,st(.026,.012,l)); c=mix(c,C(60,220,214),o*np.exp(-(q/.2)**2)*.5); return mix(c,C(130,255,238),g),r,m,np.maximum(e,g)
def head2(p0):
    d=W1.body(p0); h=hd(sym(p0)); d=su(d,cone(h,(.10,-2.12,5.37),(.47,-1.46,5.53),.055,.075)*HS,.05)
    for i in range(4): d=su(d,ell(h,(.12+.02*i,-2.45+.22*i,5.20+.05*i),(.055,.075,.04))*HS,.035)                                          # щитки на носу
    return np.maximum(d,-p0[...,2])
def web():
    def shape(w): V=S.V; a=noise(V*A(7,7,7),3); k,_=cell(V*5.5,9); return .012*(a-.5)-.010*st(.10,.0,k),dict(a=a,k=k)
    def paint(c,x,cv): c=c*(.72+.45*x['a'])[:,None]; c=mix(c,c*A(.3,.45,.7),st(.12,.0,x['k'])*.7); return wear(c,cv,.5,.5),.4,0,0
    return shape,paint
cf=grade(W1.cfins,1.35,1.02,1.05)
def pfin(V,c,r,m,e): b=cf(V); return c,r,m,e+.5*st(.62,.95,b[:,1])
PARTS=[part('Body',head2,(-2.5,-3.4,-.1),(2.5,3.0,6.1),.0145,5600,base,(None,hide_()),(lambda V:st(.08,.22,coords(V)[3])*st(.03,.06,np.where(hd(sym(V))[:,1]<-1.5,mouth(hd(sym(V))),9)),scales(r=.075,amp=.020,flow=const(0,1,.25),ro=.36,tip=.25,dark=.6,var=.2)),post=lights),
 part('Fins',W1.fins,(-2.5,-1.4,1.3),(2.5,3.0,6.6),.0135,2800,cf,(None,web()),post=pfin),
 part('Bone',W1.bone,(-1.3,-3.1,4.1),(1.3,.9,6.5),.0085,1300,grade(W1.cbone,1.3,1.02,1.05),(None,horn(lambda V:V[:,1]*.22,24,.012,.38))),
 part('Eyes',W1.eyes,(-.7,-2.4,4.8),(.7,-1.6,5.4),.0055,200,(110,255,230),(None,plain(.08)),post=beye(hd,(.37,-1.88,5.18),(.075,.15,.058),(0,-20,0),(1,2),(120,255,226),(10,110,120),.9,slit=.8,pup=.5))]
CUTS={'Body':170,'Fins':110,'Bone':70}
def DENSE(n,p): return 1+.6*st(-1.2,-1.8,p[:,1]) if n=='Body' else np.full(len(p),{'Fins':.55,'Eyes':1.9,'Bone':.8}[n])
NAME='serpent'; GLOW=('Eyes',)
