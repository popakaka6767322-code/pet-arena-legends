# Каменный голем: глыбы с трещинами, сколами и мхом, в щелях светится сердцевина
from human import *
W1=old('golem')
# кисти: ладонь и у каждого пальца по две глыбы вместо одного комка
W1.RK[:]=[k for k in W1.RK if k[2] not in(8,9,10,11,12)]+[((2.42,-.20,1.52),(.70,.58,.52),8)]+[((x,y,z),r,s) for x,s0 in ((1.98,9),(2.41,10),(2.84,11)) for (y,z),r,s in (((-.56,1.36),(.24,.34,.33),s0),((-.80,.94),(.23,.29,.33),s0+30),((-.70,.52),(.20,.24,.27),s0+60))]+[((1.74,-.42,1.50),(.22,.30,.28),12),((1.62,-.74,1.16),(.19,.25,.29),42)]; cb=grade(W1.crocks,1.25,1.02,1.1)
def rocks(p): return W1.rocks(p)
def veins(V,c,r,m,e):   # огонь сердцевины просвечивает в самых глубоких щелях
    d=st(.03,-.02,W1.core(V)-.02); return mix(c,C(120,255,160),d*.8),r,m,np.maximum(e,d*.8)
def ccore(V): k=noise(V*2.4,3); return mix(np.broadcast_to(C(24,60,42),V.shape).copy(),C(150,255,180),st(.45,.75,k))
def pcr(V,c,r,m,e): t=np.clip(e*3,0,1); return c,r,m,e+.10+.35*st(.55,.95,c[:,1])
def pmet(V,c,r,m,e): b=W1.cmetal(V); w=st(.75,.95,b[:,1])*st(.05,.2,b[:,1]-b[:,2]); return mix(c,C(190,255,190),w),r,m*(1-w),e+.9*w
PARTS=[part('Body',rocks,(-3.4,-1.8,-.1),(3.4,1.5,7.2),.0165,7000,cb,(None,stone(1.55,.075,.9,.75,moss=.85,mc=(92,140,50))),post=then(runeglow(cb,lambda c:st(.62,.8,c[:,1])*st(.12,.22,c[:,1]-c[:,0])),veins)),
 part('Core',W1.core,(-3.0,-1.3,0),(3.0,1.2,6.2),.03,900,ccore,(None,plain(.6,em=.5)),post=lambda V,c,r,m,e:(c,r,m,.15+.8*st(.4,.9,c[:,1]))),
 part('Crystals',W1.cryst,(-3.7,-1.4,2.7),(3.8,2.2,7.6),.0125,1100,grade(W1.ccr,1.15,1.,1.),(None,ice(2.4,.03,.1,.35,(210,255,214))),flat=True,post=pcr),
 part('Metal',W1.metal,(-3.3,-1.2,1.7),(3.3,1.1,3.2),.013,1300,grade(W1.cmetal,1.3,1.,1.),(None,metal(.4,.75,.018,.4,(64,110,92))),post=pmet),
 part('Eyes',W1.eyes,(-.8,-1.6,5.4),(.8,-.8,6.1),.008,200,(200,255,180),(None,glowing(1.,.3)))]
CUTS={'Body':220,'Metal':70}
def DENSE(n,p): return 1+.5*st(4.9,5.2,p[:,2])*st(-.4,-.8,p[:,1]) if n=='Body' else np.full(len(p),{'Core':.3,'Crystals':.7,'Eyes':.9,'Metal':.8}[n])
NAME='golem'; GLOW=('Eyes',)
