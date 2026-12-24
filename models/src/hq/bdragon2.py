# Костяной дракон: старая кость с трещинами и порами, рваные перепонки, внутри призрачное пламя подсвечивает рёбра
from human import *
W1=old('bdragon'); from bdragon import HO,SPN,WW,WT,WS,WE; from anim_bdragon import B as BN
SCALE=1.9; fl=boneflow(BN,rev=(),down=0,sig=.8)
SC=A(0,-.2,2.55)
def pb(V,c,r,m,e):   # огонь внутри освещает кость изнутри
    q=V-SC; d=np.linalg.norm(q*A(1,.55,1),axis=1); g=np.exp(-(d/.85)**2)*np.clip((S.n0*-q).sum(1)*1.2+.15,0,1); p=sym(V)-HO; h=st(.05,-.03,ell(p,(.36,-.42,.08),(.22,.26,.19),(0,-20,20))); t=np.exp(-(np.linalg.norm((sym(V)-HO-A(0,-.7,-.45))*A(1,.6,1.3),axis=1)/.35)**2)*st(.3,-.3,S.n0[:,2])*.0
    c=mix(c,C(20,8,34),h*.85); return mix(c,C(170,90,255),np.clip(g*.9,0,1)),r,m,np.clip(e+g*.75+h*.08,0,1)
bb=lambda V: mix(np.broadcast_to(C(206,190,152),V.shape).copy(),C(150,126,100),st(1.2,.1,V[:,2])*.5)
bn=lambda k=1.: bone(fl,amp=.022*k,ks=.95,stain=(96,66,48))
def rib(V): p=sym(V); return np.minimum.reduce([cone(p,WW,q,.09,.02) for q in WT])
def cwing(V): r=np.linalg.norm(sym(V)-A(*WW),axis=1); c=mix(np.broadcast_to(C(112,58,140),V.shape).copy(),C(46,22,74),st(.5,4.,r)); return mix(c,C(170,96,150),st(.40,.02,rib(V))*.35)
def web():
    def shape(w): V=S.V; k,_=cell(V*2.2+noise(V*3,5)[:,None]*.5,3); a=noise(V*9,3); s=lic(V,lambda p:(lambda q:q/np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-6))(p-np.where(p[:,:1]>0,1,-1)*A(WW[0],0,0)-A(0,WW[1],WW[2])),A(5,5,5),3,n=9,step=.08); return .02*(a-.5)+.03*(s-.5)+.018*st(.07,.0,k),dict(k=k,a=a,s=s)
    def paint(c,x,cv): c=c*(.55+.5*x['s']+.4*(x['a']-.5)+.2)[:,None]; c=mix(c,c*A(.5,.3,.4),st(.08,.0,x['k'])*.8); return wear(c,cv,.5,.4),.75,0,0
    return shape,paint
def edge(V,c,r,m,e):   # рваные края тлеют
    p=sym(V); o=np.linalg.norm(p-A(*WW),axis=1); n=noise(V*1.5+A(3,1,7),11)*.65+noise(V*3.6,12)*.35; k=(n-.665+.055*st(1.,3.6,o))*.5; g=st(-.045,-.005,k); return mix(c,C(196,110,255),g*.8),r,m,e+g*.55
def csoul(V): return mix(np.broadcast_to(C(214,150,255),V.shape).copy(),C(112,48,236),st(2.3,3.05,V[:,2]))
def chorn(V): q=sym(V)-HO; return mix(np.broadcast_to(C(134,108,92),V.shape).copy(),C(44,30,44),st(.1,2.1,q[:,1]))
def fbody(p0):
    p=sym(p0); d=W1.body(p0); q=p-HO
    for i in range(4): d=su(d,ell(q,(.10,-.75-.22*i,.24-.075*i),(.055,.09,.05)),.035)                      # бугры на морде
    d=su(d,cone(q,(.10,-.55,.30),(.48,-.16,.36),.07,.11),.05); return ss(d,chain(q,[(0,.45,.30,.014),(.02,.1,.44,.014),(0,-.3,.40,.012),(.02,-.7,.28,.010)],.01),.025)
PARTS=[part('Body',fbody,(-5.4,-5.1,-.02),(5.4,7.3,7.0),.0195,9600,bb,(None,bn()),post=pb),
 part('JawBone',W1.jawb,(-.6,-4.95,4.4),(.6,-2.75,5.7),.0095,700,bb,(None,bn(.6))),
 part('Horns',W1.horns,(-1.2,-3.0,5.5),(1.2,-.5,7.4),.0115,560,chorn,(None,horn(lambda V:V[:,1]*.35,34,.022,.5))),
 part('Wings',W1.wings,(-5.4,-1.0,2.6),(5.4,2.5,6.9),.0165,3200,cwing,(None,web()),post=edge),
 part('Soul',W1.soul,(-.7,-1.7,1.8),(.7,1.3,3.3),.014,600,csoul,(None,glowing(.95,.4))),
 part('Eyes',W1.eyes,(-.6,-3.6,5.6),(.6,-3.1,6.0),.007,160,(214,140,255),(None,glowing(1.,.2)))]
CUTS={'Body':260,'Wings':130}
def DENSE(n,p): return 1+.9*st(-2.7,-3.0,p[:,1])*st(4.4,4.7,p[:,2]) if n=='Body' else np.full(len(p),{'Wings':.6,'Soul':.35,'Eyes':.7,'Horns':.8,'JawBone':1.4}[n])
NAME='bdragon'; GLOW=('Soul','Eyes')
