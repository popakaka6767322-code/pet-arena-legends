# Горгулья: тёсаный камень со сколами, трещинами и лишайником, жилы под «кожей», ржавые кандалы, на груди тлеет знак
from human import *
W1=old('gargoyle'); from gargoyle import SH,EL,WR,HA,LG,WS,WW,WT,sign; from anim_gargoyle import B as BN
def fbody(p0):
    p=sym(p0); d=W1.body(p0); d=flesh(d,p,[(*LG[0],.42),(*LG[1],.29),(*LG[2],.17)],.08); a,b=A(*SH),A(*EL); u=b-a
    d=su(d,cone(p,a+u*.25+A(.03,-.13,0),a+u*.85+A(.0,-.11,0),.17,.11),.05); d=su(d,cone(p,a+u*.2+A(.08,.13,0),a+u*.85+A(.03,.1,0),.15,.10),.05); f=A(*WR)-b; d=su(d,cone(p,b+f*.08+A(.10,0,0),b+f*.7+A(.05,0,0),.13,.09),.05)      # бицепс, трицепс, предплечье
    for i in range(3): d=su(d,cone(p,(.18,-.32+.05*i,3.34-.22*i),(.52,-.02+.02*i,3.46-.23*i),.05,.04),.05)                                                             # рёбра
    d=su(d,cone(p,(.10,-.55,4.10),(.80,-.10,4.22),.06,.07),.06); d=su(d,chain(p,[(.05,-.98,4.76,.05),(.24,-.92,4.80,.065),(.44,-.66,4.90,.05)],.03),.04)                   # ключица, бровь
    for i in range(3): d=su(d,cone(p,(.05,-1.04+.05*i,4.66+.05*i),(.16,-.96+.05*i,4.72+.05*i),.026,.02),.03)                                                            # складки на переносице
    d=su(d,chain(p,[(.12,-1.02,4.44,.045),(.26,-.90,4.38,.05),(.34,-.70,4.26,.03)],.03),.04); return np.maximum(d,-p0[...,2])
bs=lambda V: mix(np.broadcast_to(C(128,130,140),V.shape).copy(),C(176,170,158),noise(V*1.1,8))
def pbody(V,c,r,m,e):
    p=sym(V); c=mix(c,C(30,28,38),st(.03,-.03,ell(p,(.21,-.88,4.68),(.17,.14,.11),(0,-20,18)))*.85); x,z=V[:,0],V[:,2]; q=np.hypot(x,z-3.62); s=np.minimum(np.abs(q-.27),stroke(x,z,[(0,3.80,0,3.40),(-.16,3.64,0,3.50),(.16,3.64,0,3.50),(-.09,3.80,.09,3.80)])); f=(V[:,1]<-.1)*(np.abs(z-3.62)<.5); w=st(.045,.022,s)*f; g=np.exp(-(s/.09)**2)*f; k=cracks(V*1.5,6); h=st(.05,.015,k)*np.exp(-(np.linalg.norm((V-A(0,-.5,3.6))*A(1,.8,1),axis=1)/.8)**2)
    c=mix(c,C(150,220,70),np.clip(g*.5+h*.8,0,1)); return mix(c,C(214,255,140),w),r,m,np.clip(e+w+h*.8+g*.2,0,1)
def rib(V): p=sym(V); r=np.minimum.reduce([cone(p,WW,q,.085,.02) for q in WT[:-1]]+[cone(p,WS,WW,.17,.12)]); return r
def pwing(V,c,r,m,e): k=st(.02,.10,rib(V)); c=mix(c,c*A(.62,.52,.66),k*.9); return c,r,m,e
def chorn(V): t=np.where(V[:,2]>4.6,st(4.95,5.6,V[:,2]),1.); return mix(np.broadcast_to(C(70,62,66),V.shape).copy(),C(214,200,168),t)
PARTS=[part('Body',fbody,(-2.0,-1.4,-.05),(2.0,3.4,5.3),.0125,7000,bs,(None,stone(2.6,.035,.88,.85,moss=.62,mc=(122,142,84))),post=pbody),
 part('JawBone',lambda p0:W1.jaw(sym(p0)),(-.45,-1.2,4.0),(.45,-.2,4.45),.0075,240,bs,(None,stone(5,.012,.88,.7))),
 part('Wings',W1.wings,(-3.8,.3,2.1),(3.8,1.8,6.2),.0135,3000,bs,(None,stone(1.9,.028,.9,.8,moss=.5,mc=(122,142,84))),post=pwing),
 part('Horns',W1.horns,(-.9,-1.2,4.1),(.9,1.0,5.8),.0075,760,chorn,(None,horn(lambda V:V[:,1]*.6+V[:,2]*.4,30,.012,.55))),
 part('Irons',W1.irons,(-1.95,-.8,1.5),(1.95,.6,4.7),.0085,1500,(126,100,86),(None,metal(.45,.8,.012,.9,(136,64,28)))),
 part('Eyes',W1.eyes,(-.4,-1.0,4.55),(.4,-.7,4.8),.005,150,(214,255,120),(None,glowing(1.,.2)))]
CUTS={'Body':180,'Wings':130,'Irons':110}
def DENSE(n,p): return 1+.7*st(4.15,4.35,p[:,2])*st(.1,-.2,p[:,1]) if n=='Body' else np.full(len(p),{'Wings':.62,'Horns':.8,'Irons':.75,'Eyes':.9,'JawBone':1.2}[n])
NAME='gargoyle'; GLOW=('Eyes',)
