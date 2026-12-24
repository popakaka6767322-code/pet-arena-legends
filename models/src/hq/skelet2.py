# Скелет-страж: старая кость в трещинах, позеленевшая бронза, рваная ткань, огонь в груди и в глазах
from human import *
W1=old('skelet'); from skelet import SH,EL,WR,LG,CL,FL,suv,suv2,BL
CQ=[]
for k,(a,b,w,t,n,*q) in enumerate(CL):
    s=np.cross(b-a,n); s/=np.linalg.norm(s)
    for j in (-1,0,1): L=(1.,.82,.93,.7,1.05)[(k*2+j)%5]; e=a+(b-a)*L+s*j*w*.75; CQ.append(strip([a+s*j*w*.55,(a+s*j*w*.62+e)/2+n*.05,e+n*.03*j],n+s*.18*j,w*.50,.018,'feather' if (k+j)%2 else 'leaf',9))
verd=lambda f:grade(f,1.2,1.1,1.0)
def parmor(V,c,r,m,e):   # чеканка на шлеме, зелень остаётся матовой
    g=st(.02,.10,c[:,1]-c[:,0]); return c,r+.35*g,m*(1-.8*g),e
def cfire(V): return W1.cfire(V)
def ft(V): z=V[:,2]; return np.where(z>4.6,st(5.35,6.25,z),st(3.2,3.75,z))
def psw(V,c,r,m,e): y,z,x=suv2(V); n=noise(V*A(3,7,7),12); k=st(.55,.72,n)*(z>.45); c=mix(c,C(120,62,34),k*.6); return c,r+.35*k,m*(1-.6*k),e
def csh(V): return W1.cshield(V)
def psh(V,c,r,m,e):
    x,z,n=suv(V); r_=np.hypot(x,z); red=(c[:,0]>c[:,1]*1.9); sc=np.minimum(stroke(x,z,[(-.62,.30,-.18,-.44),(-.50,.42,-.30,.10),(.28,.60,.62,.24)]),9); k=st(.022,.008,sc)*(r_<.85); c=mix(c,c*.35,k); return c,np.where(red,.8,r),np.where(red,0,m),e
def pbone(V,c,r,m,e): p=sym(V); k=np.exp(-(np.linalg.norm(p-A(0,0,3.35),axis=1)/.40)**2); q=np.exp(-(np.linalg.norm(p-A(.195,-.5,4.8),axis=1)/.13)**2); return mix(c,C(255,150,60),k*.45),r,m,e+.35*k+.3*q
cb=grade(W1.cbody,1.35,1.02,1.1)
PARTS=[part('Body',W1.body,(-1.35,-.8,-.02),(1.35,.6,5.4),.0088,6800,cb,(None,bone(amp=.010,ks=.75)),post=pbone),
 part('JawBone',W1.jawb,(-.45,-.75,4.05),(.45,.1,4.75),.0055,420,(224,204,164),(None,bone(amp=.005,ks=.8))),
 part('Armor',W1.armor,(-1.3,-.8,.4),(1.3,.65,5.75),.0085,2600,verd(W1.bronze(W1.armor)),(None,metal(.36,.8,.014,.2,(60,96,80))),post=parmor),
 part('Shield',W1.shield,(.4,-1.4,1.7),(2.2,.5,3.75),.0085,900,verd(csh),(None,metal(.4,.75,.014,.25,(60,96,80))),post=psh),
 part('Sword',W1.sword,(-1.3,-1.2,1.85),(-.95,-.1,5.15),.007,600,grade(W1.csword,1.1,1.05,1.),(None,metal(.3,.8,.008,.2,(110,58,34))),post=psw),
 part('Cloth',None,(-.9,-.75,1.0),(.9,.85,2.85),.0085,0,lambda V:(lambda d,t,x,i:mix(mix(np.broadcast_to(C(176,40,40),V.shape).copy(),C(70,22,30),st(.35,1,t)),C(230,172,84),(np.abs(t-.10)<.035)*.9))(*nearest(V,CQ)),(None,cloth(.05,DOWN,130,.95,fray=.5,dirt=lambda V:st(1.9,1.2,V[:,2])*.6)),strips=CQ),
 part('Runes',W1.runes,(-1.25,-.85,2.8),(-1.0,-.35,4.4),.006,240,(255,170,60),(None,glowing(1.,.3))),
 part('Fire',W1.fire,(-.4,-.7,3.0),(.4,1.3,6.5),.009,700,(255,180,60),(None,flame(t=ft))),
 part('Eyes',W1.eyes,(-.35,-.55,4.65),(.35,-.3,4.95),.006,140,(255,214,96),(None,glowing(1.,.3)))]
CUTS={'Body':190,'Armor':130}
def DENSE(n,p): return 1+.7*st(4.2,4.35,p[:,2])*st(.1,-.1,p[:,1]) if n=='Body' else np.full(len(p),{'JawBone':1.5,'Cloth':.65,'Fire':.5,'Runes':.4,'Eyes':1.}.get(n,.85))
NAME='skelet'; GLOW=('Runes','Fire','Eyes')
