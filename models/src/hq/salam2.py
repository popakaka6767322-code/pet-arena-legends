# Саламандра: чешуя из остывшей лавы, в трещинах жар, гребень из языков пламени, раздутое светящееся горло
from human import *
W1=old('salam'); from salam import HO,SPN,SW_,LV as LP_,FL as FL0,F_,B_; from anim_salam import B as BN
SCALE=1.55; g=np.random.RandomState(5); FF=[]
for a,b,w,t,n,s,q in FL0:
    a,b=A(*a),A(*b); L=np.linalg.norm(b-a); u=(b-a)/L; tail=a[1]>4.8
    for k in range(3 if not tail else 2):
        sx=(0,-1,1)[k]; l=L*(1 if k==0 else g.uniform(.5,.72)); o=A(sx*.16*w/.3,g.uniform(-.12,.2)*(k>0),0); d=u+A(sx*.30,g.uniform(-.1,.25)*(k>0),0); d/=np.linalg.norm(d); c=a+o; wv=A(g.choice([-1,1])*.10*L,.05,0)
        FF.append(strip([c,c+d*l*.35+wv*.8,c+d*l*.72-wv*.7,c+d*l+wv*.4],A(.35+sx*.5,-1,.2) if k else A(1,.25,0),w*(1. if k==0 else .72),.09,'lock',9))
for s in FF: s['seg']=5
FW=[]
def fbody(p0):
    p=sym(p0); d=W1.body(p0); q=p-HO; d=flesh(d,p,[(*F_[0],.42),(*F_[1],.3),(*F_[2],.21)],.08,.6); d=flesh(d,p,[(*B_[0],.5),(*B_[1],.34),(*B_[2],.21)],.08,.6)
    for i in range(6): d=su(d,cone(p,(.62,-.55+.30*i,2.0-.04*i),(.86,-.42+.30*i,1.45),.06,.05),.09)                                       # рёбра
    d=su(d,chain(q,[(.10,-1.15,.22,.05),(.30,-.75,.40,.07),(.56,-.42,.58,.075),(.70,.0,.52,.05)],.03),.05)                                    # гребень над глазом
    d=su(d,chain(q,[(.0,-1.28,-.10,.05),(.34,-1.08,-.10,.055),(.58,-.60,-.10,.055),(.70,-.05,-.08,.05)],.03),.05)                              # губа
    for i in range(4): d=su(d,ell(q,(.0,-1.0+.30*i,.24+.09*i),(.12,.15,.07)),.05)
    return np.maximum(d,-p0[...,2])
fl=boneflow(BN,rev=('Hips','Spine','Chest','Neck','Head'),down=.1)
def hot(V): p=sym(V); s=np.minimum.reduce([np.linalg.norm(p-a,axis=1)-r*(.8+.6*noise(p*4,i)) for i,(a,r) in enumerate(LP_)]); return s
def lava(V,c,r,m,e):   # жар в щелях и пятнах
    s=hot(V); k,_=cell(V*1.7+noise(V*2.4,8)[:,None]*.9,7); z=st(.45,.75,noise(V*.9,12))*st(.02,.35,V[:,2]); w=st(.075,.02,k)*z; h=st(.09,-.02,s); k2,_=cell(V*6,3); h2=h*st(.05,.22,k2)*0+h; g=np.exp(-(np.maximum(s,0)/.16)**2)*.5+np.exp(-(k/.14)**2)*z*.45
    c=mix(c,C(255,84,14),np.clip(g,0,1)*.8); c=mix(c,C(255,150,40),np.maximum(h,w)); c=mix(c,C(255,226,130),st(-.05,-.16,s)*st(.02,.12,k2)); c=mix(c,C(130,30,10),h*st(.06,.0,k2)*.8); return c,r,m,np.clip(e+np.maximum(h*(.55+.45*st(.02,.12,k2)),w)+g*.25,0,1)
cb=lambda V: mix(mix(np.broadcast_to(C(74,48,54),V.shape).copy(),C(46,30,42),st(.2,.9,S.n0[:,2])),C(150,86,62),st(.0,-.8,S.n0[:,2])*.7)
def cfl(V): t=nearest(V,FF)[1]; return mix(mix(mix(np.broadcast_to(C(255,246,180),V.shape).copy(),C(255,186,50),st(0,.28,t)),C(255,96,20),st(.25,.62,t)),C(190,24,20),st(.62,1.02,t))
def cthr(V): q=V-HO; k,_=cell(V*4.2,3); c=mix(np.broadcast_to(C(255,214,110),V.shape).copy(),C(244,92,26),np.clip(st(-.55,-.2,q[:,2])+.35*(noise(V*5,3)-.3),0,1)); return mix(c,C(150,34,16),st(.10,.02,k)*.75)
PARTS=[part('Body',fbody,(-2.0,-3.6,-.02),(2.0,5.7,2.95),.0135,6200,cb,(None,scales(r=lambda q:.085+.04*st(.4,1.8,q[:,2]),amp=.034,flow=fl,ro=.62,tip=.45,dark=.42)),post=lava),
 part('JawBone',lambda p0:W1.jaw(sym(p0)),(-.75,-3.5,1.45),(.75,-1.6,2.0),.0095,420,(120,70,56),(None,scales(r=.07,amp=.018,flow=const(0,1,-.2),ro=.6))),
 part('Throat',W1.throat,(-.6,-2.9,1.1),(.6,-1.4,2.0),.0095,300,cthr,(None,glowing(.8,.4))),
 part('Claws',W1.clw,(-2.2,-3.5,-.02),(2.2,1.9,2.1),.0085,1100,(232,206,160),(None,bone(amp=.004,ks=.7))),
 part('Flames',None,(-.9,-1.7,.9),(.9,6.5,4.0),.013,0,cfl,(None,strips(FF,f=9,amp=.03,ro=.6,root=1.0,var=.12,tip=0,kd=.0)),post=lambda V,c,r,m,e:(c,r,m,np.clip(.95-.45*nearest(V,FF)[1],0,1)),strips=FF,seg=5),
 part('Eyes',W1.eyes,(-.8,-2.8,2.25),(.8,-2.3,2.7),.007,200,(255,238,120),(None,plain(.06)),post=beye(lambda p:p-HO,(.52,-.3,.4),(.15,.17,.135),(0,-20,20),(0,2),(255,226,90),(230,90,10),.9,slit=1.1,pup=.55,look=(.75,-.62,.25)))]
CUTS={'Body':170}
def DENSE(n,p): return 1+.6*st(-1.6,-2.1,p[:,1]) if n=='Body' else np.full(len(p),{'Flames':.42,'Throat':.6,'Eyes':1.5,'Claws':.55,'JawBone':1.1}[n])
NAME='salam'; GLOW=('Throat','Flames','Eyes')
