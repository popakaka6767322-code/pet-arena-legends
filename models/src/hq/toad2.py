# Болотный шаман: мокрая бородавчатая кожа, складки на горле, плащ из камыша, кувшинка, посох с болотным огнём
from mon import *
W1=old('toad'); from toad import RD,LP,FL,PC,ST,LA,HA,NK; from anim_toad import B as BN
RQ=quills(RD,1.05,.045,'lock',7,.12); PQ=quills(LP,1.05,.022,'leaf',6)
for s_ in RQ: s_['P']=np.array(s_['P'],float)+np.array(s_['n'],float)*.08      # накидка поверх бородавок
for s in RQ: s['seg']=4
for s in PQ: s['seg']=3
W1.fing=W1.grip=FAR_
HANDS=lambda p0: two(p0,lambda p:talon(p,(1.61,-.60,1.60),(.02,-.75,-1),(-.55,.2,-.4),.088,n=4,curl=(6,24,24),spread=20,L=(2.6,2.2,1.6),wr=.2,flip=-1,claw=1.6),lambda p:grip(p,(1.62,-.80,1.42),(1.60,-.56,1.72),.090,.085,.2,n=3))
HR_=lambda V: st(1.78,1.66,V[:,2])*(np.abs(V[:,0])>1.2)*(V[:,2]>.5)*(V[:,1]<-.3)
def fbody(p0):
    p=sym(p0); d=W1.body(p0)
    for i in range(4): d=su(d,chain(p,[(.0,-1.22+.07*i,2.98-.13*i,.05),(.42,-1.08+.07*i,3.02-.13*i,.05),(.74,-.72+.07*i,3.12-.12*i,.035)],.03),.06)     # складки горла
    d=su(d,chain(p,[(.0,-1.32,3.40,.05),(.44,-1.20,3.43,.055),(.82,-.80,3.52,.06),(.98,-.42,3.60,.05)],.03),.05); d=su(d,chain(p,[(.40,-1.06,3.86,.05),(.62,-1.02,3.82,.055),(.84,-.86,3.90,.045)],.03),.05)   # губа, мешки под глазами
    d=su(d,chain(p,[(.38,-.93,4.26,.05),(.62,-.90,4.32,.06),(.84,-.72,4.22,.05)],.03),.05)                                                                    # верхние веки
    for i in range(3): d=su(d,chain(p,[(.10,-1.13+.03*i,2.0-.26*i,.05),(.55,-.96+.03*i,1.96-.25*i,.05),(.85,-.55,1.94-.25*i,.03)],.03),.08)                   # складки живота
    a,b=HANDS(p0); return np.maximum(np.minimum(su(d,a,.05),b),.01-p0[...,2])
def pbody(V,c,r,m,e): k,_=cell(V*2.6+noise(V*3,8)[:,None]*.8,5); w=st(.26,.36,k)*st(-.3,.3,S.n0[:,2]+.3*V[:,1]+.2); return mix(c,C(38,82,58)*(.7+.6*noise(V*9,2))[:,None],w*.55),r-.12*noise(V*2,4),m,e
WET=lambda V:0
def ceye(V): return np.broadcast_to(C(250,186,52),V.shape).copy()
def creed(V): d,t,x,i=nearest(V,RQ); c=mix(np.broadcast_to(C(98,82,34),V.shape).copy(),C(206,168,78),st(.0,.7,t)); return mix(c,C(104,150,52),st(.45,.7,noise(V*1.5,4))*.7)
def pstaff(V,c,r,m,e): q=V-ST; w=np.abs((q[:,2]-1.0)%1.9-.1)<.14; s=.6+.5*np.abs(np.sin(q[:,2]*70)); return np.where(w[:,None],C(190,46,40)*s[:,None],c),r,m,e
def plamp(V,c,r,m,e): g=np.exp(-(np.linalg.norm(V-LA,axis=1)/.20)**2); return mix(c,C(90,255,220),g*.6),r,m*(1-g),e+.5*g
def plily(V,c,r,m,e): return c,r,m,e
PARTS=[part('Body',fbody,(-2.1,-1.7,-.05),(2.1,1.2,4.6),.0135,6900,grade(W1.cbody,1.5,1.0,1.1),(None,hide(8,.018,.36,3.0,kd=.6)),(HR_,hide(20,.006,.36,kd=.6)),post=then(pbody,clawpaint(HANDS,(92,84,58),(34,30,26)))),
 part('Reeds',None,(-1.8,-.4,1.0),(1.8,1.8,3.5),.013,0,creed,(None,strips(RQ,f=17,amp=.022,ro=.9,root=.6,var=.35)),strips=RQ,seg=4),
 part('Lily',W1.lily,(-1.3,-1.35,3.8),(1.3,1.25,4.8),.0115,760,grade(W1.clily,1.35,1.,1.05),(None,skin(.004,.006,.38,kw=0)),post=plily),
 part('Flower',None,(-.25,-.95,4.25),(.9,.2,5.0),.008,0,lambda V:mix(mix(np.broadcast_to(C(255,220,150),V.shape).copy(),C(255,226,240),st(.0,.25,nearest(V,PQ)[1])),C(232,70,142),st(.35,1,nearest(V,PQ)[1])),(None,strips(PQ,kind='leaf',f=26,amp=.005,ro=.45,root=.95,var=.1)),strips=PQ,seg=3),
 part('Staff',W1.staff,(-2.2,-1.9,-.02),(-1.3,.2,5.1),.010,1100,(128,86,54),(None,wood(const(0,0,1),.03,10,.85,moss=.8,n=10,step=.06)),post=pstaff),
 part('Lamp',W1.lamp,(-1.95,-1.95,3.5),(-1.3,-1.25,4.6),.0075,760,(150,104,52),(None,metal(.4,.75,.008,.6,(60,110,96))),post=plamp),
 part('Flame',W1.flame,(-1.8,-1.8,3.7),(-1.45,-1.4,4.25),.0075,160,(120,255,226),(None,glowing(1.,.3))),
 part('Bones',W1.bones,(-1.3,-1.5,1.8),(1.3,.2,2.8),.0075,760,(232,216,176),(None,bone(amp=.004,ks=.8))),
 part('Rope',W1.rope,(-1.2,-1.4,1.3),(1.95,.35,3.1),.009,460,(164,110,62),(None,cloth(.03,const(1,.3,.6),90,.95))),
 part('Pistil',W1.pistil,(FL[0]-.2,FL[1]-.2,FL[2]-.05),(FL[0]+.2,FL[1]+.2,FL[2]+.3),.0055,80,(255,196,50),(None,scales(r=.022,amp=.008,ro=.6))),
 part('Eyes',W1.eyes,(-.85,-1.0,3.8),(.85,-.45,4.35),.0075,300,ceye,(None,plain(.06)),post=beye(lambda p:p,(.59,-.72,4.09),(.23,.2,.215),(0,0,14),(2,0),(255,190,50),(170,84,14),.35,slit=.95,pup=.62,white=(110,120,50)))]
CUTS={'Body':170}
def DENSE(n,p): return 1+.6*st(3.0,3.2,p[:,2])*st(-.2,-.5,p[:,1]) if n=='Body' else np.full(len(p),{'Flame':.3,'Pistil':.4,'Rope':.5,'Eyes':1.5,'Staff':.65,'Reeds':.7,'Flower':.8,'Lily':.8,'Lamp':.8,'Bones':.8}[n])
NAME='toad'; GLOW=('Flame',)
