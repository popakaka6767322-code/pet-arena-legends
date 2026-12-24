# Древень: ствол в глубокой коре с мхом и лишайником, лицо в складках коры, крона из настоящих листьев
from human import *
W1=old('treant'); from treant import CR,SL,BD,NC,SH,EL,WR,HA; from anim_treant import B as BN; from props import clump
BQ=quills(BD,1.05,.05,'lock',7,.1)
for s in BQ: s['seg']=4
def crown0(p): return W1.crown(p)+.10
def leaves_():   # листья торчат из комьев кроны наружу и вниз
    g=np.random.RandomState(11); o=[]
    for (c,r),n in list(zip(CR,(26,22,22,24,18,18,20)))+list(zip(SL,(20,14,20,13,9,9))):
        c,r=A(*c),A(*r); k=np.arange(n)+.5; ph=np.arccos(1-1.75*k/n); th=np.pi*(1+5**.5)*k+g.uniform(0,6); D=np.stack([np.cos(th)*np.sin(ph),np.sin(th)*np.sin(ph),np.cos(ph)],1)
        for d in D:
            a=c+d*r*.93
            if min(np.linalg.norm((a-A(*c2))/A(*r2)) for c2,r2 in CR+SL if A(*c2) is not c and not np.allclose(c2,c))<.82: continue
            v=d*A(1,1,.7)+g.normal(size=3)*.28+A(0,0,-.35); v/=np.linalg.norm(v); L=g.uniform(.42,.66); n_=d+A(0,0,.7); o.append(strip([a-v*.06,a+v*L*.5+A(0,0,.05),a+v*L+A(0,0,-.10)],n_,g.uniform(.19,.27),.022,'leaf',6))
    for s in o: s['seg']=3
    return o
CQ=leaves_(); RN=np.random.RandomState(3).uniform(size=(2000,3))
GR=(C(60,132,38),C(26,84,40),C(226,176,48),C(206,84,34))
def ccrown(V):
    d,t,x,i=nearest(V,CQ); k=st(.02,.0,d); r=RN[i]; n=noise(V*1.3,12); c=np.broadcast_to(GR[0],V.shape).copy(); c=mix(c,GR[1],st(.4,-.6,S.n0[:,2])*.8); c=mix(c,GR[2],st(.56,.72,n)*.7); q=mix(c,C(150,196,62),(r[:,0]*.7*st(.1,1,t))); q=mix(q,GR[2],(r[:,1]>.82)*.85); q=mix(q,GR[3],(r[:,2]>.90)*.9*st(.2,.9,t)); return mix(c*.6,q,k)
def wrinkle(p0):
    p=sym(p0); d=W1.body(p0); e=lambda c,r,rot=(0,0,0):ell(p,c,r,rot)
    for i in range(3): d=su(d,cone(p,(.10,-1.02+.02*i,6.02+.14*i),(.62-.05*i,-.80+.03*i,6.16+.12*i),.05,.035),.06)                                         # складки лба
    for i in range(3): d=su(d,chain(p,[(.24,-1.22,5.10-.10*i,.05),(.52+.05*i,-1.08,4.86-.10*i,.06),(.66+.05*i,-.92,4.50-.12*i,.03)],.04),.07)             # щёки
    d=su(d,chain(p,[(.0,-1.24,4.74,.07),(.28,-1.20,4.80,.075),(.52,-1.02,4.72,.05)],.04),.06); d=su(d,chain(p,[(.0,-1.26,4.38,.09),(.28,-1.20,4.42,.08),(.48,-1.04,4.52,.05)],.04),.06)   # губы
    d=su(d,chain(p,[(.20,-1.16,5.30,.05),(.42,-1.20,5.24,.06),(.66,-1.0,5.32,.045)],.04),.05); return np.maximum(d,-p0[...,2])
fl=boneflow(BN,rev=(),down=.0,sig=.6)
def pbody(V,c,r,m,e): k=st(.62,.75,noise(V*2.6,77))*st(-.1,.4,S.n0[:,2]+.5*noise(V*1.3,5)-.2); c=mix(c,C(176,186,132)*(.7+.5*noise(V*14,6))[:,None],k*.55); d=st(.32,.12,np.linalg.norm(sym(V)-A(.42,-1.02,5.42),axis=1)); return mix(c,C(255,170,60),d*.45),r,m,np.maximum(e,d*.30)
VT=np.linspace(0,1,40); VV=np.stack([1.28*np.cos(VT*9+.6),1.28*np.sin(VT*9+.6)+.05,2.6+VT*2.0],-1); VV[:,:2]*=np.interp(VV[:,2],[2.6,3.2,4.4],[.86,.77,1.0])[:,None]; VQ=[]
for i in range(0,40,2): o=VV[i]*A(1,1,0); o/=np.linalg.norm(o); u=(-1)**(i//2); VQ.append(strip([VV[i],VV[i]+o*.17+A(0,0,u*.14),VV[i]+o*.24+A(0,0,u*.34)],o+A(0,0,.3),.17,.02,'leaf',6))
for s in VQ: s['seg']=3
def cvine(V): d,t,x,i=nearest(V,VQ); return mix(np.broadcast_to(C(92,84,44),V.shape),mix(np.broadcast_to(C(44,112,48),V.shape),C(140,196,70),t),st(.02,.0,d))
def pshroom(V,c,r,m,e): d,_=dots(V*7,8); up=S.n0[:,2]; c=mix(c,C(255,236,206),st(.30,.22,d)*st(.1,.4,up)); return mix(c,C(236,206,170),st(-.2,-.6,up)),r,m,e
def pegg(V,c,r,m,e): return mix(c,C(60,104,140),st(.62,.7,noise(V*22,4))*.8),r,m,e
PARTS=[part('Body',wrinkle,(-3.0,-1.7,-.05),(3.0,1.5,7.9),.0185,6400,grade(W1.cbody,1.35,1.0,1.1),(None,wood(fl,.13,4.6,.9,moss=.95,mc=(92,140,46),n=16,step=.10)),post=pbody),
 part('Crown',crown0,(-3.4,-1.2,4.0),(3.4,2.1,9.0),.026,1700,ccrown,(None,shingle('scale',r=.17,amp=.09,flow=const(0,.1,-1),strand=0,ro=.75,tip=.3,var=.4,dark=.4)),(on(CQ),strips(CQ,kind='leaf',f=16,amp=.018,ro=.6,root=.8,var=.25)),strips=CQ,seg=3),
 part('Beard',None,(-1.2,-1.8,2.8),(1.2,-.5,4.7),.013,0,lambda V:mix(np.broadcast_to(C(76,112,44),V.shape).copy(),C(176,206,96),st(.2,1,nearest(V,BQ)[1])),(None,strips(BQ,f=16,amp=.03,ro=.95,root=.6,var=.3)),strips=BQ,seg=4),
 part('Vines',lambda p:chain(p,[(*q,.065) for q in VV[::2]],.02),(-1.7,-1.7,2.2),(1.7,1.8,5.0),.0125,700,cvine,(None,wood(const(1,1,.1),.012,12,.8,n=8,step=.05)),(on(VQ),strips(VQ,kind='leaf',f=22,amp=.010,ro=.5,root=.8,var=.2)),strips=VQ,seg=3),
 part('Nest',W1.nest,(.8,-.9,5.5),(2.3,.6,6.3),.0105,420,(170,122,66),(None,wood(lambda V:(lambda q:np.stack([-q[:,1],q[:,0],.35*np.sin(q[:,2]*40+q[:,0]*9)],1)/np.maximum(np.linalg.norm(q,axis=1,keepdims=True),.1))(V-NC),.06,12,.9,n=9,step=.05))),
 part('Eggs',W1.eggs,(1.1,-.6,5.6),(2.0,.3,6.2),.009,160,(150,210,232),(None,plain(.35)),post=pegg),
 part('Shrooms',W1.shrooms,(-1.6,-1.3,1.2),(1.6,-.2,4.3),.0105,360,(204,62,34),(None,skin(.002,.004,.45,kw=0)),post=pshroom),
 part('Eyes',W1.eyes,(-.7,-1.2,5.2),(.7,-.7,5.6),.007,160,(255,196,64),(None,plain(.08)),post=beye(lambda p:p,(.42,-.93,5.4),(.13,.1,.1),(0,0,0),(0,2),(255,196,60),(190,80,10),1.,pup=.40))]
CUTS={'Body':170,'Crown':90}
def DENSE(n,p): return 1+.7*st(4.2,4.4,p[:,2])*st(6.3,6.1,p[:,2])*st(-.6,-.9,p[:,1]) if n=='Body' else np.full(len(p),{'Eggs':.5,'Nest':.6,'Shrooms':.6,'Eyes':1.6,'Vines':.5,'Crown':.62,'Beard':.7}[n])
NAME='treant'; GLOW=('Eyes',)
