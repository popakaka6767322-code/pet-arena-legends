# Скелет и движения грозового грифона
from rigkit import *
from griffin import ARM,FE
B={'Hips':(None,(0,1.7,2.9),(0,.8,2.95)),'Spine':('Hips',(0,.8,2.95),(0,-.35,3.0)),'Chest':('Spine',(0,-.35,3.0),(0,-1.05,3.4)),'Neck':('Chest',(0,-1.05,3.4),(0,-1.7,4.35)),'Head':('Neck',(0,-1.7,4.35),(0,-3.0,4.6)),
 'Tail1':('Hips',(0,2.2,2.95),(0,2.8,2.6)),'Tail2':('Tail1',(0,2.8,2.6),(0,3.3,2.05)),'Tail3':('Tail2',(0,3.3,2.05),(0,4.3,2.05))}
for s,x in (('L',1),('R',-1)):
    a=[tuple(q*A(x,1,1)) for q in ARM]; B['WingA'+s]=('Chest',a[0],a[1]); B['WingB'+s]=('WingA'+s,a[1],a[2]); B['WingC'+s]=('WingB'+s,a[2],(a[2][0]+1.1*x,a[2][1]+.6,a[2][2]+1.2))
class Gr(Quad):
    def wings(s,a,b,c,sweep=0): return {'Wing%s%s'%(k,q):(sw*0,x*v,-x*sw) for q,x in (('L',1),('R',-1)) for k,v,sw in (('A',a,sweep),('B',b,0),('C',c,0))}   # плюс опускает крыло, sweep отводит назад
    def extra(s,kind,t):
        if kind=='idle': return s.wings(3*S_(t),3*S_(t,1,-.1),4*S_(t,1,-.2))
        if kind=='walk': return s.wings(-4+4*S_(t,2),4*S_(t,2,-.1),5*S_(t,2,-.2))
        if kind=='run': return s.wings(24+34*S_(t,1,.05),4+20*S_(t,1,-.1),4+18*S_(t,1,-.22))
        k=lambda *v: key(t,(0,.22,.55,.68,.85,1),v)
        if kind=='hit': return s.wings(k(0,34,16,8,3,0),k(0,-14,6,4,0,0),k(0,-18,8,4,0,0))
        return s.wings(k(0,-10,30,42,44,44),k(0,-10,8,12,14,14),k(0,-8,-6,2,4,4),12)
Q=Gr(B,[(.6,-.8,2.85),(.72,-.5,1.85),(.74,-1.0,.95),(.74,-.9,.32),(.74,-1.7,.1)],[(.52,1.55,2.75),(.74,1.1,1.8),(.72,2.1,1.08),(.73,1.92,.3),(.73,1.2,.12)],{'F':[(-1.0,-.32),(.45,-.32)],'B':[(-.85,-.3),(.25,-.3)]},
 dict(Hips=.72,Spine=.7,Chest=.88,Neck=.6,Head=.62,Tail1=.2,Tail2=.14,Tail3=.18,FUp=.48,FLow=.3,FFoot=.22,FPaw=.24,BUp=.55,BLow=.36,BFoot=.25,BPaw=.26),(3.35,2.5),(.3,-.1),(.6,.95),1.35,
 hop=.26,flex=.8,neck=.8,mf=-.1,fall=dict(drop=1.33,neck=40,head=14,ff=-50,bf=-52,fy=-.7,by=-.35,tail=-14,tip=14))
BONES,weights,SMOOTH=Q.BONES,Q.weights,6
def fix(V,W,names): return W
def bind(o,v,near,inv,names):
    if o in('Eyes','Crest'): return np.tile(one(names,'Head'),(len(v),1))
    if o[:4]=='Wing':   # перо целиком держится за своё место на крыле
        s='L' if v[:,0].mean()>0 else 'R'; q=v*A(1 if s=='L' else -1,1,1); D=np.stack([blade(q,*it) for it in FE]); arm=chain(q,[(*ARM[0],.3),(*ARM[1],.2),(*ARM[2],.13)],.1); r=np.where((arm<D.min(0))[:,None],q,np.stack([it[0] for it in FE])[D.argmin(0)])
        pos=[]                                                       # место вдоль крыла: 0 плечо, 1 локоть, 2 кисть
        for x in r: pos.append(min(((np.linalg.norm(x-(ARM[j]+(ARM[j+1]-ARM[j])*k)),j+k) for j in (0,1) for k in np.linspace(0,1,11)))[1])
        e=np.array(pos); w=np.zeros((len(v),len(names))); b=st(.8,1.2,e); c=st(1.7,2.0,e); ch=.6*st(.25,0,e)*(np.linalg.norm(q-ARM[0],axis=1)<.45)
        w[:,names.index('WingA'+s)]=(1-b)*(1-ch); w[:,names.index('Chest')]=ch*(1-b); w[:,names.index('WingB'+s)]=b*(1-c); w[:,names.index('WingC'+s)]=b*c; return w
    H=np.array([BONES[n][1] for n in names]); T=np.array([BONES[n][2] for n in names]); W=weights(v,names,H,T); lg=np.array([n[0]=='F' and Q.leg(n) for n in names]); r=np.zeros((len(v),len(names)))
    for i in range(inv.max()+1):
        m=inv==i; c=v[m].mean(0)
        if c[2]>3: r[m]=one(names,'Head')
        elif c[1]>.4: r[m]=one(names,Q.paw(c))
        else: w=W[m]*lg; r[m]=w/w.sum(1,keepdims=True)
    return r
def strike(t):   # встаёт на дыбы, взмах крыльев, удар когтями и клювом
    k=lambda *v: key(t,(0,.34,.48,.58,.7,1),v); u=k(0,1,.75,0,0,0); f=(k(0,-.5,-1.3,-1.15,-1.1,0),k(0,1.75,1.5,0,0,0)); back=.25*max(0,sin(np.pi*np.clip((t-.72)/.26,0,1)))
    b=(k(0,0,0,0,0,0),0,k(0,-6,14,22,18,0),k(0,0,10,16,12,0))
    return Q.solve(dict(Hips=k(0,-30,-24,3,1,0),Spine=k(0,-8,-6,2,0,0),Chest=k(0,-4,2,4,2,0),Neck=k(0,14,10,22,16,0),Head=k(0,24,14,-8,-4,0),Tail1=k(0,24,10,-10,-4,0),Tail2=k(0,14,8,-6,0,0),Tail3=(0,0,12*S_(t,2)*(1-t)),**Q.wings(k(0,-16,38,54,26,0),k(0,-8,-6,26,10,0),k(0,-14,-22,18,8,0))),
      A(0,k(0,.35,-.5,-.95,-.9,0),k(0,-.12,-.05,-.22,-.2,0)),{'FL':(f[0],f[1]+back,k(0,35,-30,0,0,0),k(0,40,-28,0,0,0)),'FR':(f[0]*.85,f[1]*.86+back,k(0,45,-15,0,0,0),k(0,45,-18,0,0,0)),'BL':b,'BR':b})
ANIMS=Q.anims(strike,1.2); SPEED=Q.SPEED; CAM=(3.4,26)
