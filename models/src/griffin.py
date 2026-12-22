from sdf import *
PV,HS=A(0,-1.75,4.5),1.2
def hd(p): return (p-PV)/HS+PV
RF=ruff([(-1.75,4.35,.46),(-1.45,3.98,.6),(-1.1,3.55,.74),(-.65,3.2,.82)],5,.85,.3)
CREST=[(A(x,-1.85+y,4.95-abs(x)*.3),A(x*2.6,-1.0+y+.2*abs(x),5.55-abs(x)*.9),.16,.08,A(0,.3,-1),.015,-.2) for x,y in ((0,0),(.17,.03),(.32,.1))]
HAIR=[(A(0,-1.6,3.2),A(0,-1.65,2.2),.3,.15,A(0,-1,0)),(A(.3,-1.45,3.1),A(.45,-1.5,2.15),.28,.13,A(.3,-1,0)),(A(.66,-.6,1.95),A(.86,-.1,1.35),.24,.1,A(1,0,0)),(A(.72,-.85,1.9),A(.8,-.72,1.3),.22,.1,A(.4,-1,0)),(A(.72,1.75,2.2),A(.86,2.4,1.75),.24,.1,A(1,0,0)),(A(0,3.55,2.0),A(0,4.35,2.35),.24,.16,A(1,0,0)),(A(.08,3.55,2.0),A(.32,4.25,2.1),.2,.12,A(1,0,0)),(A(0,3.55,1.95),A(0,4.2,1.75),.2,.13,A(1,0,0))]
def head(p):
    h=ell(p,(0,-1.95,4.62),(.46,.6,.46)); h=su(h,ell(p,(.26,-2.05,4.45),(.25,.38,.28)),.12); h=su(h,cone(p,(.1,-2.52,4.83),(.42,-2.05,4.92),.09,.12),.1); return ss(h,ell(p,(.36,-2.36,4.66),(.13,.17,.09),(0,-20,20)),.05)
def body(p0):
    p=sym(p0); d=ell(p,(0,-.6,2.9),(.84,1.1,1.0)); d=su(d,cone(p,(0,-.1,2.95),(0,1.5,2.9),.72,.55),.35); d=su(d,ell(p,(0,1.6,2.8),(.66,.78,.74)),.3); d=su(d,cone(p,(0,-1.0,3.4),(0,-1.7,4.4),.7,.46),.3)
    d=su(d,head(hd(p))*HS,.14); d=su(d,chain(p,[(.6,-.8,2.8,.54),(.72,-.6,1.85,.34),(.73,-.75,1.45,.22)]),.2)
    d=su(d,chain(p,[(.52,1.55,2.7,.64),(.74,1.1,1.8,.44),(.72,2.1,1.08,.23),(.73,1.92,.34,.25)]),.2); d=su(d,paw(p,.74,1.77),.1)
    d=su(d,chain(p,[(0,2.2,2.95,.2),(0,2.8,2.6,.13),(0,3.3,2.05,.11),(0,3.65,2.0,.14)]),.12)
    d=spikes(d,p,RF,.05); d=spikes(d,p,HAIR,.07); return np.maximum(d,-p0[...,2])
E1,E2=A(.62,-.08,.78),A(.22,.97,-.06); WN=np.cross(E1,E2); WN/=np.linalg.norm(WN)
ARM=[A(.5,-.35,3.55),A(1.15,.15,4.45),A(1.75,-.25,5.35)]
def feathers():
    out=[]
    for lay,(n,L1,L2,w,off) in enumerate([(12,2.75,1.55,.27,0),(10,1.55,.95,.25,.1),(8,.85,.6,.22,.18)]):
        for i in range(n):
            t=i/(n-1); al=radians(8+92*t**.8); u=E1*cos(al)+E2*sin(al); s=(1-t)*2; j=min(int(s),1); o=ARM[j]+(ARM[j+1]-ARM[j])*(s-j) if t<1 else ARM[0]; L=L1+(L2-L1)*t+.12*(i%2)
            out.append((o+WN*off,o+WN*off+u*L,w,.075,WN,.04,-.22))
    return out
FE=feathers()
def wing(p):
    d=chain(p,[(*ARM[0],.3),(*ARM[1],.2),(*ARM[2],.13)],.1)
    for it in FE: d=add(d,p,lambda q:blade(q,*it),np.minimum(it[0],it[1])-it[2],np.maximum(it[0],it[1])+it[2],.02)
    return d
def wingl(p): return wing(p*A(-1,1,1))
def beak(p0):
    p=sym(p0); h=hd(p); d=chain(h,[(0,-2.4,4.6,.3),(0,-2.8,4.6,.23),(0,-3.12,4.44,.14),(0,-3.24,4.2,.06),(0,-3.2,4.06,.015)],.06); d=ss(d,ell(h,(.17,-2.62,4.7),(.05,.09,.04)),.02); d=np.minimum(d,chain(h,[(0,-2.35,4.36,.2),(0,-2.75,4.3,.13),(0,-3.0,4.26,.03)],.05))*HS
    d=np.minimum(d,chain(p,[(.73,-.78,1.5,.19),(.74,-1.0,.95,.165),(.74,-.9,.32,.2)],.06))
    for a,q in ((-28,.62),(0,.74),(28,.62),(180,.42)):
        u=A(sin(radians(a)),-cos(radians(a)),0); o=A(.74,-.92,.24); e=o+u*q; d=su(d,chain(p,[(*o,.17),(*(o+u*q*.55+A(0,0,.06)),.13),(*(e-A(0,0,.08)),.11)],.05),.05); d=su(d,cone(p,e-A(0,0,.06),e+u*.3-A(0,0,.22),.075,.01),.03)
    return np.maximum(np.minimum(d,claws(p,.74,1.77)),-p0[...,2])
def eyes(p0): return ell(hd(sym(p0)),(.355,-2.35,4.655),(.07,.13,.062),(0,-18,20))*HS
EL,WH=C(150,222,255),C(240,250,255)
def cbody(p0):
    c,N,ao,cv=paintbase(body,p0,C(88,104,142),C(128,146,184),C(52,60,92),C(206,220,240),C(28,32,56)); p=sym(p0); x,y,z=p[...,0],p[...,1],p[...,2]; h=hd(p)
    sh=(.55+.45*ao)*(.86+.28*noise(p*A(10,3,6),3))
    w=np.maximum(st(-.7,-1.25,y)*st(2.6,3.6,z),st(3.9,4.4,z)*(y<-.6)); c=c+(C(236,238,244)*sh[...,None]-c)*(w*.92)[...,None]; c=mix(c,C(120,140,186),w*st(.2,-.9,cv)*.7)
    c=mix(c,C(168,178,204),inside(ell(p,(0,-1.5,2.6),(.5,.5,.8)),.2)*.6); c=mix(c,C(58,68,108),inside(ell(h,(0,-1.75,5.05),(.34,.9,.24)),.08)*.85)
    c=mix(c,C(40,44,78),st(3.5,3.8,y)*.8); c=mix(c,C(44,50,84),inside(ell(h,(.4,-2.2,4.62),(.2,.45,.12),(0,0,20)),.05)*.85); c=mix(c,C(18,18,34),inside(ell(h,(.36,-2.36,4.655),(.12,.215,.11),(0,-18,20)),.02)*.9)
    d=np.where(x>.3,np.minimum(bolt(y,z,[(1.2,3.35),(1.55,2.95),(1.38,2.85),(1.75,2.3),(1.5,2.2),(1.45,1.65)]),bolt(y,z,[(-.95,2.9),(-.6,2.55),(-.78,2.45),(-.45,1.95)])),9)
    c=mix(c,EL,np.exp(-(d/.1)**2)*.55); return mix(c,WH,1-st(.018,.04,d))
def cwing(p):
    lay=np.zeros(p.shape[:-1]); t=lay.copy(); D=lay+9; k=0; u0=lay.copy()
    for i,it in enumerate(FE):
        a,b=it[0],it[1]; u=b-a; d=blade(p,*it); w=d<D; s=np.cross(u,WN); s/=np.linalg.norm(s); t=np.where(w,np.clip((p-a)@u/(u@u),0,1),t); u0=np.where(w,(p-a)@s,u0); lay=np.where(w,0 if i<12 else 1 if i<22 else 2,lay); D=np.minimum(D,d)
    base=np.where((lay==0)[...,None],C(48,58,100),np.where((lay==1)[...,None],C(86,104,150),C(150,164,196))); c=base*(.8+.4*noise(p*A(7,7,7),3))[...,None]
    c=mix(c,C(206,220,244),st(.55,1,t)*np.where(lay==0,.25,.45)); c=mix(c,C(24,28,56),st(.4,.0,t)*.5); c=mix(c,C(214,226,246),(1-st(.008,.024,np.abs(u0)))*.55)
    f=(lay==0)*st(.45,.75,t); k=cracks(p*A(2.6,2.6,2.6)+noise(p*4,9)[...,None]*.4,7); c=mix(c,EL,f*np.exp(-(k/.14)**2)*.6); c=mix(c,WH,f*(1-st(.015,.05,k))); c=mix(c,EL,(lay==0)*st(.86,1,t)*.8)
    return mix(c,C(150,164,196),inside(chain(p,[(*ARM[0],.3),(*ARM[1],.2),(*ARM[2],.13)],.1)-.03,.03)*.9)
def cwingl(p): return cwing(p*A(-1,1,1))
def cbeak(p0): p=sym(p0); h=hd(p); hi=p[...,2]>3; t=np.where(hi,st(-2.6,-3.2,h[...,1]),st(.16,.03,p[...,2])); c=mix(np.broadcast_to(C(238,172,58),p.shape).copy(),C(74,52,48),t*.85); return c*(.82+.34*noise(p*A(6,6,9),3))[...,None]*(1-.25*np.where(hi,0,(1-st(.0,.12,(p[...,2]*7)%1))))[...,None]
def ceyes(p0): return mix(np.broadcast_to(C(120,205,255),p0.shape).copy(),WH,1-st(.02,.09,np.linalg.norm(hd(sym(p0))-A(.4,-2.38,4.66),axis=-1)))
def crest(p0): return blades(sym(p0),[(hd2(a),hd2(b),w*HS,t*HS,n,q,k*HS) for a,b,w,t,n,q,k in CREST],.03)
def hd2(a): return (a-PV)*HS+PV
def ccrest(p0): t=along(sym(p0),[(hd2(a),hd2(b),w*HS,t*HS,n,q,k*HS) for a,b,w,t,n,q,k in CREST]); return mix(mix(np.broadcast_to(C(60,76,132),p0.shape).copy(),EL,st(.2,.75,t)),WH,st(.7,1,t))
W=(.25,-1.2,2.7),(4.2,3.4,7.9)
PARTS=[('Body',body,(-1.9,-2.9,-.1),(1.9,4.6,5.6),.045,10500,False,1024,cbody,.7,0),('WingR',wing,*W,.045,3000,False,512,cwing,.55,.12),('WingL',wingl,(-W[1][0],W[0][1],W[0][2]),(-W[0][0],W[1][1],W[1][2]),.045,3000,False,512,cwingl,.55,.12),
 ('Bone',beak,(-1.3,-3.7,-.05),(1.3,2.1,5.2),.032,2400,False,256,cbeak,.35,0),('Crest',crest,(-1.3,-2.4,4.6),(1.3,-.4,6.0),.028,500,False,256,ccrest,.5,.4),('Eyes',eyes,(-.7,-2.8,4.4),(.7,-2.2,5.0),.013,240,False,64,ceyes,.3,1.)]
