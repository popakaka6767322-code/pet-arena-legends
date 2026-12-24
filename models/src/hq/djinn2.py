# Джинн руин: могучий торс грозовой синевы с рунами, тюрбан, жилет с золотой каймой, вместо ног вихрь песка
from mon import *
W1=old('djinn'); from djinn import SH,EL,WR,TW,TR,twist,ridges,wisps
HC,U=A(0,-.12,5.17),.50; hq=lambda p:(p-HC)/U; HP=(.3,.06,2.75)
def bod(p,only='ta'): return body(p,SH,EL,WR,HP,(.3,.06,2.3),(.3,.06,2.0),(0,.02,4.42),r=1.45,male=1.,waist=.88,arm=1.22,leg=.6,fem=-1.2,only=only)
FK=dict(up=.066,tilt=.24)
HANDS=lambda p0: two(p0,*[lambda p:talon(p,(1.62,-.34,2.94),(.05,-.5,-1),(-.8,-.6,.1),.078,n=4,curl=(10,24,26),spread=11,wr=.17,flip=-1,claw=3.,arm=(1.565,-.04,3.22))]*2)
def fbody(p0):
    p=sym(p0); x,y,z=p[...,0],p[...,1],p[...,2]; b=np.where(z<3.3,np.maximum(bod(p),(np.hypot(x,y)-np.interp(z,[2.2,2.45,2.65,2.85,3.05,3.3],[.15,.30,.44,.53,.585,.8]))*.8),bod(p)); fa,fb=fiend(hq(p)); fa=np.maximum(fa,np.minimum((z-5.29)/U,(x-.42)/U)); d=np.minimum(su(b,fa*U,.07),fb*U); a,b=HANDS(p0); return np.minimum(su(d,a,.05),b)
def cbody(V): p=sym(V); c=mix(np.broadcast_to(C(58,132,206),V.shape).copy(),C(34,78,168),st(3.6,2.8,V[:,2])*.6); return mix(c,C(116,196,236),st(.2,.9,S.n0[:,2])*.35)
RN=[(1.02,4.36,1.20,4.06),(1.20,4.06,1.05,3.92),(1.05,3.92,1.24,3.72),(.16,4.12,.40,4.22),(.40,4.22,.54,4.02),(.24,3.94,.40,4.02),(.40,4.02,.44,3.84)]
def pbody(V,c,r,m,e):
    p=sym(V); q=hq(p); h=st(-1.2,-1.05,q[:,2]); ey=st(.32,.12,np.linalg.norm((q-A(.29,-.70,.03))/A(1.3,1.6,.8),axis=1)); mw=st(.04,-.05,np.minimum(chain(q,[(0,-.90,-.56,.12),(.20,-.84,-.52,.11),(.40,-.62,-.40,.05)],.05),ell(q,(0,-.52,-.55),(.28,.30,.12))))*(q[:,2]<-.1); c=mix(c,C(18,26,84),h*ey*.85); c=mix(c,C(24,60,120),h*mw*.95)
    k=st(.026,.012,stroke(p[:,0]+.2*p[:,1],V[:,2],RN))*(V[:,1]<.1)*(V[:,2]<4.5); f=np.minimum.reduce([cone(q,(.44,-.60,-.20),(.58,-.34,-.44),.022,.006),cone(q,(.50,-.52,-.10),(.66,-.24,-.24),.018,.006)]); k=np.maximum(k,st(.01,-.005,f)*h); k=np.maximum(k,h*mw*st(.16,-.02,q[:,1]+.72)*.75); c=mix(c,C(130,255,250),k); return c,r-.2*k,m,e+.8*k
def swirlflow(p): d,k,a=twist(p); v=np.stack([-np.sin(a),np.cos(a),-.55+0*a],1); return v/np.linalg.norm(v,axis=1,keepdims=True)
def turflow(p): a=np.arctan2(p[:,1],p[:,0]); v=np.stack([-np.sin(a),np.cos(a),.25*np.cos(a)],1); return v/np.linalg.norm(v,axis=1,keepdims=True)
def turban(p): return W1.turban(p)
def pturb(V,c,r,m,e): q=V-A(0,.0,5.5); s=np.abs(np.mod(q[:,2]*7+q[:,0]*1.6*np.sign(np.sin(q[:,2]*11))-q[:,1]*.8,1)-.5); k=st(.075,.04,s)*.8; return mix(c,C(206,62,84),k),r,m,e
def gold(p0):   # серьги пересажены под новые уши
    p=sym(p0); return np.minimum(np.where((np.hypot(p[...,0]-.62,p[...,2]-4.9)<.18)&(np.abs(p[...,1])<.09),.1,W1.gold(p0)),np.hypot(np.hypot(p[...,0]-.47,p[...,2]-4.90)-.095,p[...,1]+.03)-.026)
def pgold(V,c,r,m,e): p=sym(V); k=st(.55,.8,np.abs(np.sin(p[:,2]*44)*np.sin((p[:,0]+p[:,1])*32)))*st(.0,.12,S.c0*0+.1); return mix(c,C(30,96,120),k*.75),r+.1*k,m*(1-.5*k),e
SL=[strip([A(x,y,2.86),A(x*1.35,y*1.45-.03,2.86-L*.5),A(x*1.55,y*1.6-.02,2.86-L)],A(x*.6,y,.15),w,.035,'band',9) for x,y,L,w in ((.0,-.46,1.15,.19),(-.27,-.41,.85,.16),(.29,-.40,.78,.16),(.46,.06,.72,.18),(-.46,.08,.78,.18),(.22,.48,.9,.19),(-.22,.48,.85,.19))]
def vest(p0):
    p=sym(p0); x,y,z=p[...,0],p[...,1],p[...,2]; t=bod(p,'t'); op=np.where(y<.15,.34+.14*(4.4-z)-x,-9); r=np.maximum.reduce([3.12+.0*x-z,z-4.62,x-.80,op])*.8; return su(np.maximum(np.abs(t-.045)-.028,r),np.maximum(np.abs(t-.06)-.035,np.abs(r+.035)-.035),.012)
def csash(V): return mix(np.broadcast_to(C(110,40,130),V.shape).copy(),C(206,44,70),st(.03,.0,nearest(V,SL)[0]))
def psash(V,c,r,m,e):
    p=sym(V); x,y,z=p.T; t=bod(p,'t'); op=np.where(y<.15,.34+.14*(4.4-z)-x,-9); R_=np.maximum.reduce([3.12-z,z-4.62,x-.80,op])*.8; d,tt,xx,i=nearest(V,SL); s=st(.03,.0,d); g=np.maximum(st(-.085,-.07,R_)*(1-s),s*np.maximum(st(.78,.84,np.abs(xx)),st(.88,.91,tt))); f=(1-s)*st(.80,.95,np.abs(np.sin(x*18+np.sin(z*13)*1.4)*np.sin(z*16)))*.8; g=np.maximum(g,f); return mix(c,C(246,190,84)*(.8+.35*noise(V*36,3))[:,None],g),r-.35*g,m+.55*g,e
BD=[strip([A(x,-.52+.1*abs(x)*3,4.68-.02*j),A(x*1.0,-.66,4.54-.05*j),A(x*.55,-.68+.05*j,4.36-.08*j),A(x*.2,-.60,4.05+.02*j)],A(x*2,-1,.1),.075,.05,'lock',12) for j,x in enumerate((0,-.09,.09,-.045,.045))]+mirror([strip([A(.33,-.10,4.98),A(.36,-.24,4.76),A(.30,-.40,4.56),A(.22,-.46,4.34)],(1,-.6,0),.075,.045,'lock',12),strip([A(.24,-.34,4.72),A(.22,-.50,4.56),A(.14,-.58,4.34),A(.08,-.54,4.14)],(.6,-1,0),.075,.045,'lock',12)])
fl=lambda V:nearest(V,BD)
PARTS=[part('Body',fbody,(-2.15,-1.1,2.1),(2.15,.85,5.85),.0095,4700,cbody,(None,skin(warm=(40,60,170),kw=.5,ro=.42)),post=then(pbody,bonepaint(hq,fiend,(238,232,214),(96,70,104)),clawpaint(HANDS,(40,48,84),(12,14,30),.2))),
 part('Smoke',W1.smokeall,(-1.2,-1.0,.15),(1.2,1.5,3.0),.0105,2300,grade(W1.csmoke,1.35,.95,1.2),(None,cloth(.09,swirlflow,0,.85,3.2)),post=lambda V,c,r,m,e:(c,r,m,e+.16*st(.3,.8,c@A(.3,.5,.2)))),
 part('Swirl',W1.swirl,(-.9,-.8,.2),(.9,1.2,2.7),.0075,900,(120,250,255),(None,glowing(.8,.3))),
 part('Turban',turban,(-.85,-.9,4.5),(.85,1.2,6.1),.0085,1300,(246,238,220),(None,cloth(.05,turflow,190,.85,5.)),post=pturb),
 part('Gold',gold,(-1.95,-.85,2.5),(1.95,.7,5.95),.0075,2100,(238,178,72),(None,metal(.26,.85,.005,.12,(110,52,40))),post=pgold),
 part('Sash',vest,(-1.0,-1.0,1.6),(1.0,1.0,4.75),.0095,1000,csash,(None,cloth(.03,DOWN,170,.8)),post=psash,strips=SL),
 part('Beard',None,(-.5,-.8,3.95),(.5,0,5.1),.006,0,(34,32,58),(None,strips(BD,f=14,amp=.012,ro=.5,root=.7,var=.3)),strips=BD,seg=6),
 part('Gems',W1.gems,(-.25,-.85,2.6),(.25,-.3,5.8),.006,240,(80,255,226),(None,glowing(.75,.08))),
 eye(HC,U,(.285,-.69,.055),(.125,.10,.06),(0,-14,24),iris=(210,255,255),ring=(80,220,255),glow=1.,slit=1.,pup=.25,look=(.35,-1,0))]
CUTS={'Body':130,'Gold':110,'Smoke':60}
def DENSE(n,p): return 1+.9*st(4.55,4.75,p[:,2])*st(.25,.0,p[:,1]) if n=='Body' else np.full(len(p),{'Eyes':2.2,'Smoke':.6,'Swirl':.35,'Turban':.85,'Beard':1.}.get(n,.85))
NAME='djinn'; GLOW=('Swirl','Gems','Eyes')
