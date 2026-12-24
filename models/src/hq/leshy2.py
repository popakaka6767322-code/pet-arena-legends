# Леший: тело из перевитых корней, лосиный череп с трещинами, рога в мху, плащ из прядей мха и листьев, внутри горит сердце чащи
from human import *
W1=old('leshy'); from leshy import CP,MN,TI,HG,SH,EL,WR,HA,LEG; from anim_leshy import B as BN
SCALE=1.5
CQ=quills(CP,.95,.06,'lock',7,.12); MQ=quills(MN,1.,.055,'lock',7,.12); g=np.random.RandomState(8)
for s in CQ+MQ: s['seg']=4
def leavesof(L,n,w):   # листья среди мха
    o=[]
    for a,b,_,_,nn,*q in L:
        a,b,nn=A(*a),A(*b),A(*nn)/np.linalg.norm(nn)
        for k in range(n): t=g.uniform(.05,.75); c=a+(b-a)*t+nn*.09+np.cross(b-a,nn)*g.uniform(-.16,.16); u=(b-a)/np.linalg.norm(b-a)+np.cross(b-a,nn)*g.uniform(-.5,.5)+nn*.35; u/=np.linalg.norm(u); l=g.uniform(.30,.46); o.append(strip([c,c+u*l*.5+nn*.03,c+u*l],nn+A(0,0,.3),g.uniform(.13,.18),.02,'leaf',5))
    for s in o: s['seg']=3
    return o
CL_=leavesof(CP,1,.2); ML=leavesof(MN,1,.2); CA,MA=CQ+CL_,MQ+ML; RN=np.random.RandomState(3).uniform(size=(900,3)); nw=[W1.runes]
def cmoss(Q,n):
    def f(V):
        d,t,x,i=nearest(V,Q); r=RN[i]; m=mix(np.broadcast_to(C(82,122,44),V.shape).copy(),C(38,68,42),st(.2,1,t)); m=mix(m,C(150,176,66),st(.5,.75,noise(V*2.4,4))*.8); l=mix(np.broadcast_to(C(178,72,26),V.shape),C(232,160,46),(r[:,0]>.45)*1.); l=mix(l,C(70,110,40),(r[:,1]>.6)*1.); return np.where((i<n)[:,None],m,l)*(.8+.4*r[:,2])[:,None]
    return f
def mixs(Q,n): a=strips(Q,f=13,amp=.035,ro=.95,root=.55,var=.35); b=strips(Q,kind='leaf',f=22,amp=.012,ro=.6,root=.85,var=.2); isl=lambda V:(nearest(V,Q)[3]>=n)*1.; return (None,a),(isl,b)
fl=boneflow(BN,rev=(),down=0,sig=.5,skip=[k for k in BN if k[:4]=='Cape' or k[:5]=='Charm'])
def fbody(p0):
    p=sym(p0); d=W1.body(p0); tw=lambda P,r,ph,n=9: [(*q,r) for q in P]
    for a,b,r in ((SH,EL,.30),(EL,WR,.22),(LEG[0][:3],LEG[1][:3],.34),(LEG[1][:3],LEG[2][:3],.24)):       # корни, обвившие руки и ноги
        a,b=A(*a),A(*b); u=(b-a)/np.linalg.norm(b-a); s=np.cross(u,A(0,1,0)); s/=np.linalg.norm(s); v=np.cross(u,s)
        for o in (0,2.1,4.2): d=su(d,chain(p,[(*(a+(b-a)*k+(s*cos(o+5*k)+v*sin(o+5*k))*r*(1-.25*k)),.055-.015*k) for k in np.linspace(.05,1,8)],.02),.035)
    return np.maximum(d,-p0[...,2])
RG=lambda V:(lambda p,z:np.maximum((np.abs(z-2.75)<.75)*(p[:,0]>1.5),(np.abs(z-1.6)<.75)*(p[:,0]<1.3)))(sym(V),V[:,2])
HT=A(0,-.12,4.2)
def pbody(V,c,r,m,e): k=cracks(V*A(2.2,2.2,.9),17); w=st(.075,.03,k)*RG(V); g=np.exp(-(np.linalg.norm(V-HT,axis=1)/.62)**2)*np.clip((S.n0*(HT-V)).sum(1)*2.5+.25,0,1); c=mix(c,C(150,70,255),np.clip(np.exp(-(k/.14)**2)*RG(V)*.4+g*.8,0,1)); return mix(c,C(214,160,255),w),r,m,np.clip(e+w*.95+g*.6,0,1)
def fskull(p0):
    p=sym(p0); d=W1.skull(p0)
    for a,b,r in (((.05,-1.25,5.80),(.05,-2.0,5.32),.04),((.22,-1.3,5.42),(.36,-.86,5.44),.05)): d=su(d,cone(p,a,b,r,r*.7),.04)
    return ss(d,chain(p,[(0,-.45,6.12,.012),(.02,-.8,6.12,.012),(0,-1.1,5.98,.010)],.01),.02)       # шов на черепе
bb=(214,196,154); bn=lambda **k: bone(const(0,-1,-.4),**{**dict(amp=.010,ks=.85),**k})
def pskull(V,c,r,m,e): p=sym(V); k=st(.05,-.02,ell(p,(.36,-1.08,5.66),(.2,.24,.19),(0,-20,10))); g=st(.2,-.1,V[:,1]+.75)*0; mo=st(.55,.7,noise(V*2.4,6))*st(.1,.6,S.n0[:,2])*st(-1.5,-.9,V[:,1]); c=mix(c,C(84,122,44)*(.6+.8*noise(V*18,3))[:,None],mo*.9); return mix(c,C(40,14,60),k*.9),r,m,e+k*.10
def cant(V): return mix(np.broadcast_to(C(120,88,60),V.shape).copy(),C(232,210,166),st(6.7,8.4,V[:,2]))
def eyes(p0): return W1.eyes(p0)
def pheart(V,c,r,m,e): k,_=cell(V*5,3); w=st(.10,.02,k); return mix(c,C(244,214,255),w),r,m,.55+.45*w
PARTS=[part('Body',fbody,(-2.6,-1.2,-.05),(2.6,1.1,6.1),.0155,6000,grade(W1.cbody,1.3,1.05,1.1),(None,wood(fl,.07,7,.9,moss=.9,mc=(86,132,44),n=12,step=.08)),post=pbody),
 part('Cloak',None,(-1.7,-.3,1.0),(1.7,1.7,5.4),.015,0,cmoss(CA,len(CQ)),*mixs(CA,len(CQ)),strips=CA,seg=4),
 part('Mantle',None,(-2.1,-1.1,3.9),(2.1,1.2,5.5),.014,0,cmoss(MA,len(MQ)),*mixs(MA,len(MQ)),strips=MA,seg=4),
 part('Skull',fskull,(-.7,-2.5,4.6),(.7,-.2,6.3),.0085,1700,bb,(None,bn()),post=pskull),
 part('JawBone',W1.jaw,(-.55,-2.25,4.4),(.55,-.55,5.6),.0075,760,bb,(None,bn())),
 part('Antlers',W1.antlers,(-3.0,-1.5,5.8),(3.0,.6,8.8),.0125,1900,cant,(None,wood(const(.5,0,1),.03,10,.7,moss=.8,mc=(92,136,46),n=10,step=.06))),
 part('Ropes',W1.ropes,(-2.2,-1.0,5.6),(2.5,.1,7.8),.007,120,(150,54,48),(None,cloth(.01,DOWN,90))),
 part('Charms',W1.charms,(-2.3,-1.2,5.0),(2.7,.2,7.2),.008,760,(226,206,164),(None,bone(amp=.004,ks=.8))),
 part('Heart',W1.heart,(-.4,-.55,3.7),(.4,.3,4.7),.0095,260,(176,84,255),(None,glowing(.6,.3)),post=pheart),
 part('Eyes',eyes,(-.5,-1.2,5.5),(.5,-.9,5.8),.006,140,(214,140,255),(None,glowing(1.,.2)))]
CUTS={'Body':190}
def DENSE(n,p): return np.full(len(p),{'Skull':1.5,'JawBone':1.,'Cloak':.62,'Mantle':.7,'Heart':.4,'Ropes':.3,'Charms':.8,'Eyes':.8,'Antlers':.75}.get(n,1.))
NAME='leshy'; GLOW=('Heart','Eyes')
