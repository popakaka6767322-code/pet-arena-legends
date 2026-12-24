# Небесный дракон: крупная чешуя белого золота с лазурью, щитки на брюхе, корона рогов, крылья с жилками цвета рассвета
from human import *
W1=old('drake'); from drake import F_,B_,SPN,HO,WS,WE,WW,WT,CT,TU,DW,R_ as RD_; from anim_bdragon import B as BN
SCALE=2.1; TQ=quills(TU,1.1,.05,'lock',8,.1)
for s in TQ: s['seg']=5
FL_=[(*F_[0],.44),(*F_[1],.33),(*F_[2],.24)]; BL_=[(*B_[0],.5),(*B_[1],.4),(*B_[2],.24)]
def fbody(p0):
    p=sym(p0); d=W1.body(p0); d=flesh(d,p,FL_,.12); d=flesh(d,p,BL_,.12); q=p-HO
    d=su(d,cone(q,(.16,-.72,.30),(.52,-.08,.42),.08,.12),.05); d=su(d,chain(q,[(.10,-1.92,-.36,.06),(.28,-1.5,-.40,.07),(.40,-.8,-.32,.08),(.46,-.25,-.30,.07)],.03),.06)                 # бровь, губа
    for i in range(5): d=su(d,ell(q,(.07,-1.55+.24*i,.10+.075*i),(.09,.13,.055)),.04)
    for i in range(3): d=su(d,cone(q,(.44+.02*i,-.05+.14*i,-.02-.10*i),(.56+.04*i,.22+.16*i,.0-.14*i),.07,.03),.05)
    for i in range(6): d=su(d,cone(p,(.70,-.55+.32*i,3.35-.02*i),(.62,-.70+.32*i,2.55),.08,.06),.12)
    d=su(d,cone(p,A(*WS)+A(.05,-.12,-.05),A(*WE)+A(.02,-.10,0),.2,.12),.08); return np.maximum(d,-p0[...,2])
CP=A(*[c[:3] for c in CT]); CR_=A(*[c[3] for c in CT])
def belly(V): p=sym(V); x,y,z=p.T; n=S.N; return st(.25,.6,-n[:,2]+.9*(-n[:,1])*st(-1.0,-1.6,y))*st(.62,.50,x)*st(-2.95,-2.85,y)*(np.linalg.norm(p[:,None]-CP[None],axis=2)-CR_).min(1).__lt__(.14)
fl=boneflow(BN,skip=[k for k in BN if k[:4]=='Wing' or k[:3]=='Fan'],sig=.7,down=.1)
def cbody(V):
    n=S.n0; c=np.broadcast_to(C(226,226,236),V.shape).copy(); up=st(.0,.75,n[:,2]+.25*(noise(V*.9,4)-.5)); c=mix(c,C(56,126,214),up*.85); c=mix(c,C(24,66,160),st(.55,1.,n[:,2])*st(.4,.65,noise(V*1.1,6))*.6); c=mix(c,C(246,206,120),st(.0,-.7,n[:,2])*.5); return mix(c,C(250,206,112),belly(V))
def plates():   # щитки поперёк брюха
    def shape(w): V=S.V; s=(V[:,2]*1.9*st(-1.0,-1.8,V[:,1])+V[:,1]*2.0*(1-st(-1.0,-1.8,V[:,1])))*1.0; f=s%1; return .045*(1-(1-f)**4)-.03*(f<.06),dict(f=f)
    def paint(c,x,cv): c=c*(.74+.3*x['f'])[:,None]; c=mix(c,C(150,84,36),st(.14,.0,x['f'])*.7); return wear(c,cv,.5,.4),.38,.25,0
    return shape,paint
def rib(V): p=sym(V); return np.minimum.reduce([cone(p,WW,q,.11,.02) for q in WT])
O_=lambda V:np.linalg.norm(sym(V)-A(*WW),axis=1)
def cwing(V):
    r=rib(V); t=st(.4,5.0,O_(V)+.5*(noise(V*.8,3)-.5)); c=mix(mix(mix(np.broadcast_to(C(30,70,190),V.shape).copy(),C(70,160,240),st(.1,.40,t)),C(255,176,120),st(.45,.80,t)),C(255,226,150),st(.82,1.,t)); return mix(c,C(236,226,206),st(.05,.0,r))
def web():
    def shape(w): V=S.V; k,_=cell(V*1.8+noise(V*3,5)[:,None]*.5,3); a=noise(V*9,3); o=lambda p:(lambda q:q/np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-6))(p-np.where(p[:,:1]>0,1,-1)*A(WW[0],0,0)-A(0,WW[1],WW[2])); s=lic(V,o,A(5,5,5),3,n=9,step=.08); return .015*(a-.5)+.035*(s-.5)+.022*st(.07,.0,k),dict(k=k,a=a,s=s)
    def paint(c,x,cv): c=c*(.66+.5*x['s']+.3*(x['a']-.5)+.12)[:,None]; c=mix(c,c*A(.5,.6,.85),st(.08,.0,x['k'])*.7); return wear(c,cv,.45,.4),.45,0,0
    return shape,paint
def pwing(V,c,r,m,e): d,_=dots(V*2.6,21); t=st(.4,5.0,O_(V)); s=st(.085,.03,d)*st(.62,.35,t)*st(.02,.12,rib(V)); return mix(c,C(246,252,255),s),r,m,np.clip(e+.95*s+.14*st(.5,.9,t),0,1)
def ctu(V): t=nearest(V,TQ)[1]; return mix(mix(np.broadcast_to(C(44,110,214),V.shape).copy(),C(140,216,250),st(.1,.6,t)),C(255,240,196),st(.6,1,t))
bk=lambda V:np.stack([np.linalg.norm(sym(V)-A(*t[:3]),axis=1) for t in CT[:0]] or [V[:,0]*0]).min(0)
PARTS=[part('Body',fbody,(-2.6,-5.2,-.02),(2.6,7.0,6.6),.0175,7200,cbody,(None,scales(r=lambda q:.10+.09*st(.3,2.6,q[:,2])*st(4.6,3.6,q[:,2])+.02*st(5,2,q[:,1]),amp=.050,flow=fl,ro=.34,tip=.35,dark=.52,var=.24)),(belly,plates())),
 part('JawBone',W1.jawb,(-.6,-4.85,4.2),(.6,-2.75,5.7),.0095,420,(240,206,140),(None,scales(r=.07,amp=.018,flow=const(0,1,-.2),ro=.4))),
 part('Teeth',W1.teeth,(-.45,-5.0,4.9),(.45,-3.5,5.7),.0065,520,(250,240,212),(None,bone(amp=.002,ks=.4))),
 part('Horns',W1.horns,(-2.5,-3.3,-.02),(2.5,5.9,7.4),.0135,2300,(228,170,70),(None,horn(lambda V:V[:,1]*.3+V[:,2]*.3,22,.016,.3)),post=lambda V,c,r,m,e:(c,r,m+.6,e)),
 part('Wings',W1.wings,(-5.5,-1.1,2.6),(5.5,2.6,7.0),.0165,2800,cwing,(None,web()),post=pwing),
 part('Tufts',None,(-1.4,-4.1,-.1),(1.4,7.8,6.2),.013,0,ctu,(None,strips(TQ,f=13,amp=.024,ro=.45,root=.8,var=.2)),strips=TQ,seg=5),
 part('Gems',W1.gem,(-1.2,-3.6,2.8),(1.2,1.7,6.8),.0095,300,(120,226,255),(None,glowing(.85,.1))),
 part('Eyes',W1.eyes,(-.6,-3.65,5.7),(.6,-3.2,6.1),.006,170,(120,230,255),(None,plain(.06)),post=beye(lambda p:p-HO,(.42,-.44,.12),(.09,.14,.075),(0,-20,20),(1,2),(110,226,255),(20,90,200),1.,slit=1.2,pup=.55,look=(.85,-.5,.1)))]
CUTS={'Body':200,'Wings':130,'Horns':120}
def DENSE(n,p): return 1+.9*st(-2.6,-3.0,p[:,1])*st(4.6,4.9,p[:,2]) if n=='Body' else np.full(len(p),{'Wings':.58,'Tufts':.5,'Gems':.4,'Eyes':1.6,'Horns':.62,'Teeth':.8,'JawBone':1.2}[n])
NAME='drake'; GLOW=('Gems','Eyes')
