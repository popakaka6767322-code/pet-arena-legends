# Феникс: огненное оперение от белого жара к багровым концам, хвост из пяти лент с перьями-глазками
from human import *
W1=old('phoenix'); from phoenix import HC,ARM,LG,FE,RS,TIP,SM,CR,RF; from anim_phoenix import B as BN
def fire(t): return mix(mix(mix(np.broadcast_to(C(255,236,150),t.shape+(3,)).copy(),C(255,178,40),st(0,.28,t)),C(246,84,18),st(.28,.62,t)),C(170,18,30),st(.66,1.,t))
PQ=quills(SM+RF+CR,1.1,.025,'feather',7,.1); TQ=[]; TT=[]
for s in PQ: s['seg']=4
for r in RS:   # лента хвоста: стержень с бородками по бокам, на конце широкое перо
    T=np.gradient(r,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); N=A(0,1,.2); TQ.append(strip([*r[::2]],N,.17,.05,'band',15)); TQ[-1]['seg']=8; TT.append((0.,1.)); e=r[-1]; v=T[-1]; TQ.append(strip([e-v*.45,e+v*.25,e+v*.95],N,.48,.045,'leaf',8)); TQ[-1]['seg']=5; TT.append((.55,1.05))
    for k in range(2,14,2):
        for s in (1,-1): x=np.cross(T[k],N); x/=np.linalg.norm(x); c=r[k]; L=.62+.10*sin(k*.5); u=T[k]*.85+x*s*.62; u/=np.linalg.norm(u); TQ.append(strip([c+N*.01*s,c+u*L*.55+N*.03,c+u*L],N+x*s*.25,.17,.03,'feather',6)); TQ[-1]['seg']=3; TT.append((k/14*.7,k/14*.7+.40))
TT=np.array(TT)
def tt(V): d,t,x,i=nearest(V,TQ); a=TT[i]; return a[:,0]+(a[:,1]-a[:,0])*t,t,x,i
def ptail(V,c,r,m,e):
    q,t,x,i=tt(V); b=TT[i][:,1]>1.02; k=np.hypot((t-.60)*2.4,x*1.); w=b*st(.46,.40,k); c=mix(c,C(255,214,80),b*st(.62,.55,k)); c=mix(c,C(60,190,220),w); c=mix(c,C(255,250,210),b*st(.20,.14,k)); return c,r,m,np.clip(e+.55*(1-q)+.25*np.exp(-(x/.12)**2)+b*st(.62,.55,k)*.5,0,1)
fl=boneflow(BN,skip=[k for k in BN if k[:3] in('Arm','For','Han') or k[:4]=='Tail'])
def cbody(V): c=fire(np.clip(st(3.0,5.4,V[:,2])*.42+.34+.2*(noise(V*2.4,3)-.5),0,1)); return mix(c,C(255,158,44),st(.25,.9,-S.n0[:,1])*st(4.8,4.0,V[:,2])*.6)
def pbody(V,c,r,m,e): h=sym(V)-HC; k=st(.05,-.02,ell(h,(.3,-.24,.08),(.12,.17,.11),(0,-14,20))); c=mix(c,C(90,14,20),k*.8); return c,r,m,np.clip(e+.22*st(.35,.9,c[:,1])*(1-k),0,1)
def cw(t,i,x): l=(i>=13)*.10+(i>=24)*.12; return fire(np.clip(st(.02,1.,t)*.98-l+.10*((i%2)-.5),0,1))
def ew(V,c,r,m,e,t,i):   # рукав крыла: от багрового плеча к золотой кисти
    p=sym(V); a=st(.05,.0,chain(p,[(*ARM[0],.25),(*ARM[1],.17),(*ARM[2],.09)],.08)); s=np.clip(np.linalg.norm(p-A(*ARM[0]),axis=1)/2.2,0,1); c=mix(c,c*fire(.74-.6*s)/fire(np.full(len(V),.07)),a); return c,r,m,np.clip(e+.55*(1-t)**1.4+.25*st(.9,1.,t),0,1)
def fbeak(p0): p=sym(p0); return np.minimum(np.where(p0[...,2]>4,W1.beak(p0),9.),birdleg(p,LG[1],LG[2],.72,(-32,0,32,180)))
def fclaw(p): return birdclaws(p,LG[2],.72,(-32,0,32,180))
def cbk(V): return np.where((V[:,2]>4)[:,None],mix(np.broadcast_to(C(255,190,70),V.shape).copy(),C(120,40,24),st(-.55,-.9,(V-HC)[:,1])),C(236,160,52))
def pbk(V,c,r,m,e): k=st(.012,.0,fclaw(sym(V)))*(V[:,2]<3); return mix(c,C(60,24,28),k),r-.3*k,m,e
def ppl(V,c,r,m,e): t=nearest(V,PQ)[1]; return c,r,m,np.clip(e+.5*(1-t)**1.2+.2*st(.85,1,t),0,1)
def fbody(p0): p=sym(p0); d=W1.body(p0); h=p-HC; d=su(d,cone(h,(.08,-.34,.17),(.36,-.08,.23),.045,.06),.04); return np.maximum(su(d,cone(p,(.12,-.55,3.9),(.36,-.42,3.2),.22,.18),.15),-chain(p,[(*(A(*ARM[0])*.65+A(*ARM[1])*.35),.33),(*ARM[1],.27),(*ARM[2],.2)],.08))   # рука тела вырезана: её закрывает пернатый рукав крыла
PARTS=[part('Body',fbody,(-2.6,-1.6,2.1),(2.6,.9,6.0),.0105,3400,cbody,(None,feather(r=.10,amp=.045,flow=fl)),post=pbody),
 part('Beak',lambda p0:np.minimum(fbeak(p0),fclaw(sym(p0))),(-.8,-2.0,1.2),(.8,.5,5.7),.0085,1300,cbk,(None,plain(.35,g=.004,f=30)),(lambda V:st(3,2.9,V[:,2]),scales(r=.05,amp=.013,flow=const(0,-.4,-1))),post=pbk),
 *wing2(FE,[(*ARM[0],.25),(*ARM[1],.17),(*ARM[2],.09)],380,.0135,(.2,-.7,1.9),(5.4,1.6,6.7),cw,(1,.1,.1),em=ew,cr=.11),
 part('Tail',None,(-2.6,.0,-2.6),(2.6,2.6,2.8),.012,0,lambda V:fire(np.clip(.08+.92*tt(V)[0],0,1)),(None,strips(TQ,kind='feather',f=40,amp=.009,root=.9,var=.12,kd=.2)),post=ptail,strips=TQ),
 part('Plume',None,(-1.3,-1.6,1.1),(1.3,1.2,6.9),.011,0,lambda V:fire(np.clip(.05+.95*nearest(V,PQ)[1],0,1)),(None,strips(PQ,kind='feather',f=44,amp=.008,root=.9,var=.12,kd=.3)),post=ppl,strips=PQ,seg=4),
 part('Gems',W1.gemf,(-2.6,.6,-2.2),(2.6,2.4,.3),.008,260,(255,246,180),(None,glowing(1.,.2))),
 part('Eyes',W1.eyes,(-.45,-1.4,5.35),(.45,-1.1,5.65),.005,160,(255,255,220),(None,plain(.06)),post=beye(lambda p:p-HC,(.3,-.24,.08),(.07,.1,.065),(0,-14,20),(1,2),(130,236,255),(20,90,170),1.,pup=.40,look=(.86,-.5,.1)))]
CUTS={'Body':130,'Beak':90}
def DENSE(n,p): return 1+.8*st(5.0,5.2,p[:,2]) if n=='Body' else np.full(len(p),{'WingL':.5,'WingR':.5,'Tail':.55,'Plume':.62,'Gems':.35,'Eyes':1.9,'Beak':.75}[n])
NAME='phoenix'; GLOW=('Gems','Eyes')
