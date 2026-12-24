# Грозовой грифон: орлиная голова и грудь в перьях, львиный круп в шерсти, в маховых перьях бьётся молния
from human import *
W1=old('griffin'); from griffin import PV,HS,hd,hd2,ARM,FE,CREST; from anim_griffin import B as BN
RQ=tufts_(W1.RF,1.05,.03,'feather',4,.12); HQ=tufts_(W1.HAIR,1.,.04,'lock',4,.1); W1.RF=[]; W1.HAIR=[]
FL_=[(.6,-.8,2.8,.54),(.72,-.6,1.85,.34),(.73,-.75,1.45,.22)]; BL_=[(.52,1.55,2.7,.64),(.74,1.1,1.8,.44),(.72,2.1,1.08,.23)]
def fbody(p0):
    p=sym(p0); d=W1.body(p0); d=flesh(d,p,FL_,.1); d=flesh(d,p,BL_,.1); h=hd(p); d=su(d,cone(h,(.13,-2.60,4.86),(.46,-2.06,4.93),.055,.075)*HS,.05)      # надбровный гребень
    for i in range(4): d=su(d,cone(p,(.60,.15+.24*i,3.2),(.55,.0+.24*i,2.5),.07,.05),.09)                                                          # рёбра
    return su(d,cone(p,(0,-1.15,3.0),(0,-.7,2.1),.30,.24),.2)
fe=lambda V:(lambda y,z:np.maximum(st(-.7,-1.25,y)*st(2.4,3.2,z),st(3.9,4.3,z)*(y<-.6)))(V[:,1],V[:,2])
cb=grade(W1.cbody,1.3,1.02,1.12); fl=boneflow(BN,skip=[k for k in BN if k[:4]=='Wing']); QA=RQ+HQ
def cbody(V):
    c=cb(V); d,t,x,i=nearest(V,QA); k=st(.02,.0,d); n=len(RQ); q=np.where((i<n)[:,None],mix(np.broadcast_to(C(196,206,232),V.shape),C(250,252,255),st(.2,.9,t)),mix(np.broadcast_to(C(60,70,118),V.shape),C(126,180,236),st(.5,1,t))); return mix(c,q,k)
SW=lambda c:st(.18,.38,c[:,2]-c[:,0])*st(.82,.95,c[:,2])
LAY=lambda i:(i>=12)*1+(i>=22)*1
def cw(t,i,x):
    l=LAY(i); b=np.where((l==0)[:,None],C(40,52,106),np.where((l==1)[:,None],C(86,110,170),C(170,186,222))); c=mix(b,C(214,228,250),st(.5,1,t)*np.where(l==0,.15,.6)); return mix(c,C(120,210,255),(l==0)*st(.82,1.,t)*.9)
def spark(V,c,r,m,e,t,i): k,_=cell(V*2.4+noise(V*4,9)[:,None]*.4,7); f=(LAY(i)==0)*st(.40,.7,t); w=f*st(.055,.02,k); g=f*st(.86,1.,t)*.5; return mix(mix(c,C(120,205,255),f*np.exp(-(k/.12)**2)*.6),C(232,250,255),w),r,m,np.clip(e+w+g,0,1)
cbk=grade(W1.cbeak,1.3,1.02,1.05); low=lambda V:st(1.75,1.6,V[:,2])
CQ=mirror([s for s in quills([(hd2(a),hd2(b),w*HS*1.1,t*HS,n,q,k*HS) for a,b,w,t,n,q,k in CREST],1.,.025,'feather',8) if abs(s['P'][:,0]).max()>.03])+[s for s in quills([(hd2(a),hd2(b),w*HS*1.1,t*HS,n,q,k*HS) for a,b,w,t,n,q,k in CREST],1.,.025,'feather',8) if abs(s['P'][:,0]).max()<=.03]
def pcrest(V,c,r,m,e): t=nearest(V,CQ)[1]; return c,r,m,e+.75*st(.55,1,t)
PARTS=[part('Body',fbody,(-1.9,-2.9,-.1),(1.9,4.6,5.6),.0145,4600,cbody,(None,fur(r=.115,amp=.045,flow=fl)),(fe,feather(r=.13,amp=.05,flow=fl)),(on(QA),strips(QA,kind='hair',f=14,amp=.012,root=.75,var=.2)),post=runeglow(cb,SW),strips=QA),
 *wing2(FE,[(*ARM[0],.30),(*ARM[1],.20),(*ARM[2],.12)],420,.0145,(.25,-1.2,2.7),(4.2,3.4,7.9),cw,(.4,.5,.5),em=spark,cr=.12,names=('WingR','WingL')),
 part('Bone',W1.beak,(-1.3,-3.7,-.05),(1.3,2.1,5.2),.0105,2200,cbk,(None,horn(lambda V:V[:,2]*.2,10,.004,.35)),(low,scales(r=.07,amp=.018,flow=const(0,-.3,-1)))),
 part('Crest',None,(-1.3,-2.4,4.6),(1.3,-.4,6.0),.01,0,lambda V:(lambda t:mix(mix(np.broadcast_to(C(50,68,134),V.shape).copy(),C(120,210,255),st(.2,.75,t)),C(236,250,255),st(.75,1,t)))(nearest(V,CQ)[1]),(None,strips(CQ,kind='feather',f=40,amp=.007,root=.85,var=.15)),post=pcrest,strips=CQ),
 part('Eyes',W1.eyes,(-.7,-2.8,4.4),(.7,-2.2,5.0),.0055,200,(120,205,255),(None,plain(.08)),post=beye(hd,(.355,-2.35,4.655),(.07,.13,.062),(0,-18,20),(1,2),(130,216,255),(30,80,180),.8,pup=.36))]
CUTS={'Body':150,'Bone':110}
def DENSE(n,p): return 1+.6*st(4.1,4.4,p[:,2]) if n=='Body' else np.full(len(p),{'WingL':.5,'WingR':.5,'Crest':.8,'Eyes':1.8,'Bone':.95}[n])
NAME='griffin'; GLOW=('Eyes',)
