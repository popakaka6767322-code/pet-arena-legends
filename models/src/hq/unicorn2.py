# Лунный единорог: сухие мышцы под атласной шерстью, грива и хвост из лунной воды, серебряный нагрудник, витой рог
from human import *
W1=old('unicorn'); from unicorn import F_,B_,HC,NK,MN,TP,TL,FT,HO,HT; from anim_unicorn import B as BN
def wavy(L,k,T,seg,amp,m=11):   # пряди волной
    g=np.random.RandomState(4); o=[]
    for a,b,w,t,n,*q in L:
        a,b,n=A(*a),A(*b),A(*n)/np.linalg.norm(n); l=np.linalg.norm(b-a); u=(b-a)/l; x=np.cross(u,n); c=q[1] if len(q)>1 else 0; s=g.choice([-1,1])
        P=[a+(b-a)*v+n*c*4*v*(1-v)*.5+n*c*v+x*s*amp*l*sin(v*5.2)*v for v in (0,.25,.5,.75,1.)]; o.append(strip(P,n,w*k,T,'lock',m)); o[-1]['seg']=seg
    return o
MQ=wavy(MN,.92,.06,6,.13); TQ=wavy(TL,.95,.06,5,.12); FQ=quills(FT,1.05,.035,'lock',7,.1)
for s in FQ: s['seg']=3
FL_=[(*F_[0],.5),(*F_[1],.31),(*F_[2],.2)]; BL_=[(*B_[0],.62),(*B_[1],.42),(*B_[2],.215)]
def fbody(p0):
    p=sym(p0); d=W1.body(p0); d=flesh(d,p,FL_,.09); d=flesh(d,p,BL_,.09); q=p-HC
    d=su(d,cone(q,(.16,-.44,.14),(.34,-.08,.20),.045,.06),.04); d=su(d,cone(q,(.09,-.40,.10),(.10,-1.05,-.36),.055,.05),.05); d=su(d,chain(q,[(.18,-.55,-.30,.05),(.27,-.25,-.30,.06),(.28,.05,-.16,.05)],.03),.05)    # надбровье, спинка носа, щека
    d=ss(d,cone(q,(.0,-1.44,-.66),(.17,-1.08,-.60),.012,.012),.03); d=su(d,ell(q,(0,-1.36,-.70),(.13,.10,.06)),.04)
    for i in range(5): d=su(d,cone(p,(.62,.0+.22*i,3.95),(.54,-.12+.22*i,3.15),.05,.04),.08)
    d=su(d,cone(p,(.24,-.95,4.05),(.24,-1.75,5.55),.12,.10),.10); return np.maximum(d,.14-p0[...,2])
fl=boneflow(BN)
def cbody(V):
    c=np.broadcast_to(C(214,222,246),V.shape).copy(); c=mix(c,C(252,252,255),st(.0,.9,S.n0[:,2])*.7); c=mix(c,C(128,136,206),st(-.1,-.9,S.n0[:,2])*.6); c=mix(c,C(84,102,190),st(2.3,.6,V[:,2])*.8); p=sym(V); q=p-HC; c=mix(c,C(130,126,186),inside(ell(q,(0,-1.32,-.60),(.26,.26,.22)),.12)*.75); c=mix(c,C(232,170,206),inside(W1.blade(q,(.23,.03,.36),(.34,.1,.82),.1,.09,(.3,-1,.1)),.02)*.8)
    d,_=dots(V*3.4,7); return mix(c,C(150,176,240),st(.20,.10,d)*st(1.0,1.5,V[:,1])*st(3.2,3.7,V[:,2])*.6)
def pbody(V,c,r,m,e):   # полумесяцы на боках, звёзды на лбу
    p=sym(V); y,z=p[:,1],p[:,2]; d=np.full(len(V),9.); q=p-HC
    for a,b,s in ((1.6,3.95,.36),(-.62,3.75,.3)): d=np.minimum(d,np.maximum(np.hypot(y-a,z-b)-s,s*.86-np.hypot(y-a+.17,z-b-.06)))
    for a,b,s in ((.35,3.95,.07),(.62,3.6,.06),(.12,3.5,.055),(2.1,3.45,.06),(1.15,3.4,.055),(.0,4.1,.04),(1.0,4.2,.05)): h=np.hypot(y-a,z-b); t=np.arctan2(z-b,y-a); d=np.minimum(d,h-s*(1+.45*np.cos(4*t)))
    d=np.where(p[:,0]>.2,d,9.); w=st(.012,-.012,d); g=np.exp(-(np.maximum(d,0)/.09)**2); c=mix(c,C(90,170,255),g*.55); c=mix(c,C(206,246,255),w); k=st(.05,-.02,ell(q,(.32,-.27,.0),(.08,.18,.10),(0,-14,18))); c=mix(c,C(48,50,110),k*.85); return c,r-.1*w,m,np.clip(e+w*.95+g*.15,0,1)
def water(t): return mix(mix(np.broadcast_to(C(34,52,170),t.shape+(3,)).copy(),C(54,150,240),st(.05,.55,t)),C(206,250,255),st(.55,1,t))
def pw(Q,f=1.): return lambda V,c,r,m,e:(lambda d,t,x,i:(c,r,m,np.clip(e+f*(.16+.45*st(.55,1.,t)+.18*np.exp(-(x/.14)**2)),0,1)))(*nearest(V,Q))
def chorn(V): t=st(6.6,7.9,V[:,2]); u=HT-HO; u/=np.linalg.norm(u); q=V-HO; y=q@u; s=np.cross(u,A(1,0,0)); a=np.arctan2(q@s,q[:,0]); return mix(np.broadcast_to(C(150,200,255),V.shape).copy(),C(255,255,255),np.clip(t+.35*np.sin(a+y*11),0,1))
def psil(V,c,r,m,e): k,_=dots(V*A(7,7,7),5); return c,r,m,e
PARTS=[part('Body',fbody,(-1.7,-3.8,0),(1.7,2.7,7.2),.0140,5800,cbody,(None,fur(r=.06,amp=.007,flow=fl,ro=.45,tip=.2,var=.08,dark=.76,strand=.010)),post=pbody),
 part('Silver',W1.silver,(-1.0,-2.7,-.02),(1.0,2.0,6.6),.0105,1500,(206,214,236),(None,metal(.2,.9,.005,.10,(70,80,130)))),
 part('Horn',W1.horn,(-.25,-3.5,6.2),(.25,-2.2,8.2),.0065,760,chorn,(None,glowing(.75,.2))),
 part('Mane',None,(-1.2,-3.4,2.6),(1.8,1.6,7.4),.013,0,lambda V:water(nearest(V,MQ)[1]),(None,strips(MQ,f=13,amp=.024,ro=.3,root=.85,var=.2,kd=.4)),post=pw(MQ),strips=MQ,seg=6),
 part('TailHair',None,(-1.3,1.9,.0),(1.3,5.8,5.4),.014,0,lambda V:water(np.clip(st(2.2,4.9,V[:,1]+.35*(4-V[:,2]))*.5+.5*nearest(V,TQ)[1],0,1)),(None,strips(TQ,f=13,amp=.024,ro=.3,root=.85,var=.2,kd=.4)),post=pw(TQ),strips=TQ,seg=5),
 part('Feathers',None,(-1.0,-1.2,.05),(1.0,2.1,.9),.009,0,lambda V:mix(np.broadcast_to(C(96,124,214),V.shape).copy(),C(214,240,255),st(.0,.9,nearest(V,FQ)[1])),(None,strips(FQ,f=16,amp=.014,ro=.6,root=.75,var=.2)),strips=FQ,seg=3),
 part('Eyes',W1.eyes,(-.45,-2.6,5.85),(.45,-2.2,6.2),.005,160,(170,240,255),(None,plain(.06)),post=beye(lambda p:p-HC,(.3,-.27,.0),(.05,.1,.045),(0,-14,18),(1,2),(120,214,255),(40,60,190),.9,pup=.42,look=(.88,-.46,.05)))]
CUTS={'Body':160,'Silver':90}
def DENSE(n,p): return 1+.8*st(5.3,5.6,p[:,2]) if n=='Body' else np.full(len(p),{'Horn':.8,'Mane':.55,'TailHair':.5,'Feathers':.6,'Eyes':2.,'Silver':.75}[n])
NAME='unicorn'; GLOW=('Horn','Eyes')
