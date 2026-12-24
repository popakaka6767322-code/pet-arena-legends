# Каменный голем: глыбы с трещинами, сколами и мхом, в щелях светится сердцевина
from human import *
W1=old('golem'); cb=grade(W1.crocks,1.25,1.02,1.1)
def rocks(p): return W1.rocks(p)
def veins(V,c,r,m,e):   # огонь сердцевины просвечивает в самых глубоких щелях
    d=st(.03,-.02,W1.core(V)-.02); return mix(c,C(120,255,160),d*.8),r,m,np.maximum(e,d*.8)
def ccore(V): k=noise(V*2.4,3); return mix(np.broadcast_to(C(24,60,42),V.shape).copy(),C(150,255,180),st(.45,.75,k))
def pcr(V,c,r,m,e): t=np.clip(e*3,0,1); return c,r,m,e+.10+.35*st(.55,.95,c[:,1])
def pmet(V,c,r,m,e): b=W1.cmetal(V); w=st(.75,.95,b[:,1])*st(.05,.2,b[:,1]-b[:,2]); return mix(c,C(190,255,190),w),r,m*(1-w),e+.9*w
PARTS=[part('Body',rocks,(-3.4,-1.8,-.1),(3.4,1.5,7.2),.0165,6400,cb,(None,stone(1.55,.075,.9,.75,moss=.85,mc=(92,140,50))),post=then(runeglow(cb,lambda c:st(.62,.8,c[:,1])*st(.12,.22,c[:,1]-c[:,0])),veins)),
 part('Core',W1.core,(-3.0,-1.3,0),(3.0,1.2,6.2),.03,900,ccore,(None,plain(.6,em=.5)),post=lambda V,c,r,m,e:(c,r,m,.15+.8*st(.4,.9,c[:,1]))),
 part('Crystals',W1.cryst,(-3.7,-1.4,2.7),(3.8,2.2,7.6),.0125,1100,grade(W1.ccr,1.15,1.,1.),(None,ice(2.4,.03,.1,.35,(210,255,214))),flat=True,post=pcr),
 part('Metal',W1.metal,(-3.3,-1.2,1.7),(3.3,1.1,3.2),.013,1300,grade(W1.cmetal,1.3,1.,1.),(None,metal(.4,.75,.018,.4,(64,110,92))),post=pmet),
 part('Eyes',W1.eyes,(-.8,-1.6,5.4),(.8,-.8,6.1),.008,200,(200,255,180),(None,glowing(1.,.3)))]
CUTS={'Body':220,'Metal':70}
def DENSE(n,p): return 1+.5*st(4.9,5.2,p[:,2])*st(-.4,-.8,p[:,1]) if n=='Body' else np.full(len(p),{'Core':.3,'Crystals':.7,'Eyes':.9,'Metal':.8}[n])
NAME='golem'; GLOW=('Eyes',)
