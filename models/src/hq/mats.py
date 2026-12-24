# Материалы: мех, перья, чешуя, кожа, камень, металл, ткань, дерево, кость. Существо описывает форму, краску и где какой материал
from hikit import *; import importlib,sys
from fast import noise,cell,dots,cracks,ribbons; import fast
S=type('S',(),{})(); S.dir=None; DIRECT={}   # DIRECT: деталь -> (ленты, отрезков): их сетка строится прямо, без упрощения
def nearest(p,items): return S.dir[1:] if S.dir and S.dir[0] is items and len(p)==len(S.dir[1]) else fast.nearest(p,items)
S_=S     # деталь, которую сейчас лепим: точки, нормали, кривизна
one_=lambda v: np.ones(len(S.V))*v
def _pb(f,p0,base,top,under,edge,crease,grain=(9,2.2,5),amp=.44,cs=1.):   # старая покраска, но по готовым нормалям подробной сетки
    p=sym(p0); N,cv=S.n0,S.c0*cs; c=np.broadcast_to(base,p.shape).copy(); c=mix(c,top,st(.1,.95,N[:,2])*.6); c=mix(c,under,st(.0,-.8,N[:,2])*.7); c=c*(.86+.28*noise(p*1.3,8))[:,None]
    c=mix(c,edge,st(.15,1.1,cv)*.5); return mix(c,crease,st(-.15,-1.1,cv)*.6),N,np.ones(len(p)),cv
def old(name):   # прежнее существо: его формы и краски берём как основу
    m=importlib.import_module(name); m.paintbase=_pb; m.noise=noise; m.cracks=cracks; m.shade=lambda f,q:(np.ones(len(q)),S.c0,S.n0); m.normal=lambda f,q,e=.02:S.n0; return m
def grade(f,sat=1.25,dark=.82,gam=1.15):   # старые краски бледные: насыщаем и темним
    def g(p): c=np.clip(f(p),0,1)**gam; l=c@A(.3,.59,.11); return np.clip(l[:,None]+(c-l[:,None])*sat,0,1)*dark
    return g
def wear(c,cv,kd=.6,kl=.35,at=(-.02,-.5),lt=(.1,.7)): c=mix(c,c*A(.36,.28,.40),st(*at,cv)*kd); return c+(1-c)*(st(*lt,cv)*kl*.45)[:,None]*A(1,.95,.86)
# --- направление шерсти по костям
def boneflow(B,rev=('Hips','Spine','Chest','Neck','Head'),down=.35,sig=.35,skip=()):
    n=[k for k in B if k not in skip]; H=A(*[list(B[k][1]) for k in n]); T=A(*[list(B[k][2]) for k in n]); D=T-H; L=np.linalg.norm(D,axis=1,keepdims=True); D=D/L*np.array([-1. if any(k.startswith(r) for r in rev) else 1. for k in n])[:,None]
    def f(p):
        o=np.zeros(p.shape)
        for h,t,d in zip(H,T,D): u=t-h; q=p-h; s=np.clip(q@u/(u@u),0,1); r=np.linalg.norm(q-s[:,None]*u,axis=1); o+=d*np.exp(-(r/sig)**2/2)[:,None]
        o=o/np.maximum(np.linalg.norm(o,axis=1,keepdims=True),1e-9); o[:,2]-=down; return o/np.maximum(np.linalg.norm(o,axis=1,keepdims=True),1e-6)
    return f
def const(*v): v=A(*v)/np.linalg.norm(v); return lambda p: np.broadcast_to(v,p.shape).copy()
DOWN=const(0,.15,-1)
# --- материалы: shape(вес)->сдвиг и память, paint(цвет,...)->цвет, шероховатость, металл, свечение
def shingle(kind='tuft',r=.13,amp=.06,flow=DOWN,long=None,wide=None,strand=.02,ro=.86,tip=.34,var=.34,dark=.5,seed=5,k=12,sf=17):
    long=long or dict(tuft=4.2,scale=1.75,feather=3.0)[kind]; wide=wide or dict(tuft=.88,scale=.92,feather=1.0)[kind]
    def shape(w):
        V=S.V; rf=r if callable(r) else (lambda q: np.full(len(q),r)); i,R_=scatter(V,S.F,rf,seed,(w>.2).astype(float)); H,T,I,B=tufts(V,S.N,i,R_,flow,seed+1,long=long,wide=wide,k=k,kind=kind); a=amp(V) if callable(amp) else amp
        s=lic(V,flow,A(sf,sf,sf),3) if strand else np.full(len(V),.5); s2=lic(V,flow,A(2,2,2)*sf,4,n=6,step=.03) if strand else s; return H*a+strand*(s-.5)+strand*.45*(s2-.5),dict(T=T,I=I,B=B,s=s,s2=s2)
    def paint(c,x,cv):
        rnd=np.random.default_rng(3).random(200000)[x['I']]; t=np.where(x['I']>=0,x['T'],.35)
        if kind=='tuft': c=c*(dark+.62*t+var*(rnd-.5))[:,None]*(.8+.4*x['B'])[:,None]
        elif kind=='scale': c=c*(dark+.55*t+var*(rnd-.5)+.16*x['B'])[:,None]
        else: c=c*(dark+.5*t+var*(rnd-.5))[:,None]*(.78+.4*x['B'])[:,None]
        c=c+(1-c)*(st(.72,1,t)*tip*.5)[:,None]; c=c*(.7+.6*x['s'])[:,None]*(.88+.24*x['s2'])[:,None] if strand else c; return wear(c,cv,.6,.35),ro-.1*t*(kind!='tuft'),0,0
    return shape,paint
def fur(**k): return shingle('tuft',**k)
def feather(**k): return shingle('feather',**{**dict(strand=.006,ro=.7,sf=30,tip=.2),**k})
def scales(**k): return shingle('scale',**{**dict(strand=0,ro=.5,tip=.3,r=.07,amp=.03,k=9),**k})
def skin(pore=.0022,wr=.0028,ro=.5,warm=(170,40,34),kw=.35,f=55): 
    def shape(w): V=S.V; a=noise(V*f,2); b=noise(V*A(14,14,30),7); m=noise(V*3.2,17); return pore*(a-.5)+wr*(b-.5),dict(a=a,m=m,b=b)
    def paint(c,x,cv): c=c*(.9+.13*x['a']+.1*(x['b']-.5))[:,None]; l=c@A(.3,.59,.11); c=mix(c,l[:,None]*A(*warm)/110,st(.45,.85,x['m'])*kw*.5+st(.0,-.4,cv)*kw*.8); return wear(c,cv,.45,.3),ro+.18*(x['a']-.5),0,0
    return shape,paint
def hide(size=9,amp=.012,ro=.55,wart=0,flow=None,kd=.7,kl=.4):   # толстая шкура в складках
    def shape(w):
        V=S.V; q=V*size+(noise(V*4,9)[:,None]-.5)*1.2; k,cr=cell(q,13); k2,_=cell(V*size*2.6,15); D=amp*(st(0,.3,k)-.6)+amp*.35*st(0,.3,k2)+amp*.6*(cr-.5); W=np.zeros(len(V))
        if wart: d,_=dots(V*wart,33); W=np.clip(1-d/.34,0,1)**.6*(noise(V*1.7,5)>.46); D=D+W*.03
        return D,dict(k=k,k2=k2,cr=cr,W=W)
    def paint(c,x,cv): c=c*(.68+.24*st(0,.35,x['k'])+.14*st(0,.3,x['k2'])+.22*(x['cr']-.5))[:,None]; c=c+(1-c)*(x['W']*.18)[:,None]; return wear(c,cv,kd,kl),ro+.12*(1-st(0,.3,x['k']))-.12*x['W'],0,0
    return shape,paint
def stone(size=2.4,amp=.035,ro=.88,crack=.8,moss=0,mc=(74,110,44),fine=1.):
    def shape(w):
        V=S.V; q=V*size+noise(V*2.7,9)[:,None]*.7; k,cr=cell(q,11); k2,c2=cell(V*size*3.1+noise(V*7,4)[:,None]*.5,15); g=noise(V*26,8); ch=np.where(k<.1*crack,-(1-k/(.1*crack)),0); M_=st(.52,.66,noise(V*2.1,41)*.6+noise(V*6,42)*.25+.28*np.clip(S.N[:,2],-1,1))*moss
        D=amp*(cr-.5)*.9+amp*1.2*ch+amp*.35*(c2-.5)*fine-amp*.4*(1-st(0,.12,k2))*fine+amp*.35*(g-.5)*fine; D=D*(1-M_)+M_*(.02+.035*noise(V*17,6)); return D,dict(k=k,cr=cr,c2=c2,k2=k2,g=g,M=M_)
    def paint(c,x,cv): c=c*(.74+.3*x['cr']+.2*(x['c2']-.5)+.24*(x['g']-.5))[:,None]; c=mix(c,c*A(.3,.28,.36),st(.07*crack+.02,.0,x['k'])*.8); c=wear(c,cv,.65,.6,lt=(.06,.5)); m=np.broadcast_to(C(*mc),c.shape)*(.5+1.*noise(S.V*21,6))[:,None]*(.8+.5*noise(S.V*4,3))[:,None]; return mix(c,m,x['M']),ro+.08*x['M'],0,0
    return shape,paint
def metal(ro=.34,me=.8,dent=.006,rust=.3,rc=(86,44,24),f=9):
    def shape(w): V=S.V; a=noise(V*f,2); b=noise(V*A(60,8,60),7); m=noise(V*3.1,27)*.65+noise(V*11,28)*.35; return dent*(a-.5)+dent*.25*(b-.5),dict(a=a,b=b,m=m)
    def paint(c,x,cv):
        c=c*(.78+.3*x['a']+.14*(x['b']-.5))[:,None]; cre=st(.02,-.4,cv); c=mix(c,C(*rc)*(.35+.8*x['a'])[:,None],np.clip(cre*.75+st(.56,.76,x['m'])*rust,0,.92)); d=np.clip(cre*.8+st(.56,.76,x['m'])*rust,0,1); e=st(.06,.5,cv); c=c+(1-c)*(e*.42)[:,None]; return c,ro+.4*d+.16*(x['a']-.5)-.1*e,me*(1-.75*d),0
    return shape,paint
def cloth(fold=.03,flow=DOWN,weave=170,ro=.92,ff=4.5,fray=.25,dirt=None):
    def shape(w):
        V=S.V; s=lic(V,flow,A(ff,ff,ff),21,n=10,step=.09); a=np.where(np.abs(S.N[:,0])>.6,V[:,1],V[:,0]); wv=np.sin(a*weave)*np.sin(V[:,2]*weave) if weave else np.zeros(len(V)); return fold*(s-.5)+.0014*wv,dict(s=s,w=wv)
    def paint(c,x,cv): c=c*(.72+.5*x['s'])[:,None]*(.97+.04*x['w'])[:,None]*(.86+.28*noise(S.V*5,3))[:,None]; c=mix(c,C(52,40,34),dirt(S.V)*st(.35,.7,noise(S.V*7,5))) if dirt else c; return wear(c,cv,.55,fray+.15),ro,0,0
    return shape,paint
def leather(size=22,amp=.004,ro=.5,fold=.012,kl=.5):
    def shape(w): V=S.V; k,_=cell(V*size,17); s=noise(V*A(3,3,9),21); return amp*(st(0,.3,k)-.5)+fold*(s-.5),dict(k=k,s=s)
    def paint(c,x,cv): c=c*(.78+.18*st(0,.3,x['k'])+.24*x['s'])[:,None]*(.84+.32*noise(S.V*4.3,3))[:,None]; return wear(c,cv,.65,kl),ro+.2*(noise(S.V*6,9)-.5),0,0
    return shape,paint
def wood(flow=const(0,0,1),amp=.05,f=7,ro=.88,moss=0,mc=(78,118,46),n=14,step=.1):   # кора: гребни вдоль волокон
    def shape(w):
        V=S.V; a=lic(V,flow,A(f,f,f),23,n=n,step=step); b=lic(V,flow,A(3,3,3)*f,24,n=9,step=.04); e=np.abs(a-.5)*2; ri=1-(1-np.clip(e*1.5,0,1))**2; M_=st(.52,.66,noise(V*2.1,41)*.6+noise(V*6,42)*.25+.28*np.clip(S.N[:,2],-1,1))*moss; return amp*(ri-.7)*.9+amp*.28*(b-.5)-amp*.5*st(.36,.2,noise(V*A(9,9,9),4)),dict(r=ri,b=b,a=a,M=M_)
    def paint(c,x,cv): c=c*(.42+.62*x['r']+.3*(x['b']-.5)+.18*(x['a']-.5))[:,None]; c=wear(c,cv,.6,.4); m=np.broadcast_to(C(*mc),c.shape)*(.5+1.*noise(S.V*21,6))[:,None]; return mix(c,m,x['M']),ro,0,0
    return shape,paint
def bone(flow=const(0,0,1),amp=.006,ro=.5,stain=(120,82,46),ks=.55):
    def shape(w): V=S.V; s=lic(V,flow,A(26,26,26),5,n=7,step=.03); pit,_=dots(V*7,6); pit=st(.16,.07,pit)*(noise(V*2.3,7)>.5); k,_=cell(V*2.2+noise(V*3,8)[:,None]*.8,19); cr=st(.035,.0,k)*(noise(V*1.4,9)>.5); return amp*(s-.5)-.018*pit-.014*cr,dict(s=s,pit=pit,cr=cr)
    def paint(c,x,cv): g=noise(S.V*3.3,31)*.6+noise(S.V*9,32)*.4; c=c*(.84+.28*x['s'])[:,None]; c=mix(c,C(*stain),np.clip(st(.0,-.45,cv)*ks+st(.52,.8,g)*ks*.6,0,1)); c=c*(1-.6*np.maximum(x['pit'],x['cr']))[:,None]; return wear(c,cv,.45,.5),ro+.2*(g-.5),0,0
    return shape,paint
def horn(arc,f=26,amp=.018,ro=.4,tipc=None,t0=.5):   # кольца поперёк рога; arc: длина вдоль него 0..1
    def shape(w): V=S.V; t=arc(V); r_=np.abs(np.sin(t*f+.8*noise(V*5,3))); s=noise(V*A(24,24,6),5); return amp*(r_-.6)*st(1,.7,t)+.004*(s-.5),dict(t=t,r=r_,s=s)
    def paint(c,x,cv): c=c*(.62+.4*x['r']+.2*(x['s']-.5))[:,None]; c=mix(c,C(*tipc),st(t0,1,x['t'])) if tipc else c; return wear(c,cv,.6,.4),ro,0,0
    return shape,paint
def plain(ro=.4,me=0,em=0,g=0,f=8): return (lambda w:(g*(noise(S.V*f,3)-.5),{})),(lambda c,x,cv:(wear(c,cv,.4,.35),ro,me,em))
def glowing(em=1.,ro=.4,lo=None): return (lambda w:(np.zeros(len(S.V)),{})),(lambda c,x,cv:(c,ro,0,em if lo is None else lo(S.V)*em))
def ice(size=2.2,amp=.03,ro=.12,em=.22,cr=(206,240,255)):
    def shape(w): V=S.V; k,c1=cell(V*A(size,size,size*.6),41); return amp*(c1-.5)-amp*.5*(1-st(0,.1,k)),dict(k=k,cr=c1)
    def paint(c,x,cv): c=c*(.72+.5*x['cr'])[:,None]; n=noise(S.V*4,5); c=mix(c,C(*cr),st(.1,.0,x['k'])*.7+st(.62,.8,n)*.3); c=c+(1-c)*(st(.06,.5,cv)*.6)[:,None]; return c,ro+.16*x['cr'],0,em*(.5+.5*n)+em*st(.08,0,x['k'])
    return shape,paint
def strips(items,f=22,amp=.012,ro=.7,vein=0,root=.45,tip=.35,var=.4,kind='hair',kd=.6):   # пряди, перья крыла, листья: рисунок вдоль каждой ленты
    def shape(w):
        d,t,x,i=nearest(S.V,items); a=noise(np.stack([x*f*.5+i*7.3,t*2.2,i*1.7],-1),3); b=noise(np.stack([x*f*1.3+i*3.1,t*4,i*1.7],-1),5)
        if kind=='hair': D=amp*(a-.5)*1.6+amp*.6*(b-.5)
        else:
            L=ITEM_L(items)[i]; ph=(t*L*f*(.55 if kind=='feather' else .28)-np.abs(x)*(1.1 if kind=='feather' else .9)); b=.5+.5*np.sin(ph*6.28) if kind=='feather' else np.exp(-((np.mod(ph,1)-.5)/.13)**2); a=np.exp(-(x/.1)**2); D=amp*.5*(b-.5)+amp*1.5*a*(1-t*.6)-(amp*.8*(noise(np.stack([t*9+i*3,np.sign(x)*4+i,i*0.],-1),8)>.74)*st(.45,.95,np.abs(x)) if kind=='feather' else 0)
        return D,dict(t=t,x=x,i=i,a=a,b=b)
    def paint(c,x,cv):
        rnd=np.random.default_rng(3).random(4000)[x['i']]; t=x['t']; c=c*(root+(1.02-root)*st(0,.55,t)+var*(rnd-.5))[:,None]
        c=c*(.66+.62*x['a']+.16*(x['b']-.5))[:,None] if kind=='hair' else c*(.86+.24*x['b'])[:,None]; c=c+(1-c)*(st(.7,1,t)*tip*.4)[:,None]
        if kind!='hair': c=c+(1-c)*(x['a']*.3)[:,None]*(1 if kind=='feather' else .6); c=c*(1-.28*st(.55,1,np.abs(x['x'])))[:,None]
        return wear(c,cv,kd,.35),ro,0,0
    return shape,paint
def flame(ramp=((255,244,176),(255,186,52),(246,92,18),(150,22,16)),t=None,em=1.):
    def shape(w): V=S.V; k=t(V); g=.5+.5*np.sin(V[:,0]*9+V[:,2]*4+5*noise(V*2.2,3)); return .03*(g-.5)*(1-k*.6),dict(t=k,g=g)
    def paint(c,x,cv): q=np.clip(x['t']*1.05+.3*(x['g']-.5)*(1-x['t'])+.18*(noise(S.V*A(6,6,2.5),4)-.5),0,1.05); a,b,d,e=[C(*r) for r in ramp]; c=mix(mix(mix(np.broadcast_to(a,c.shape),b,st(0,.22,q)),d,st(.2,.55,q)),e,st(.55,1.02,q)); return c,.6,0,em*(1-.62*st(.2,1,q))
    return shape,paint
# --- ленты: прядь, перо, лист, полоса ткани. (точки, нормаль, ширина, толщина, очертание)
def strip(P,n,w,T,out='lock',m=9): Q=spline(P,m); n=np.broadcast_to(A(*n),Q.shape) if np.ndim(n[0])==0 else spline(n,m); return dict(P=Q,n=n,w=w,T=T,o=out,lo=Q.min(0)-w-.06,hi=Q.max(0)+w+.06)
def ITEM_L(items): return A(*[np.linalg.norm(np.diff(s['P'],axis=0),axis=1).sum() for s in items])
def mirror(items): M_=A(-1,1,1); return items+[dict(s,P=s['P']*M_,n=s['n']*M_,lo=A(-s['hi'][0],*s['lo'][1:]),hi=A(-s['lo'][0],*s['hi'][1:])) for s in items]
def arc(P,sy=True):   # длина вдоль ломаной 0..1
    P=A(*[list(q)[:3] for q in P]); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; L=L/L[-1]
    def f(p):
        p=sym(p) if sy else p; b=np.full(len(p),9e9); t=np.zeros(len(p))
        for j in range(len(P)-1): u=P[j+1]-P[j]; c=np.clip((p-P[j])@u/(u@u),0,1); e=((p-P[j]-c[:,None]*u)**2).sum(1); t=np.where(e<b,L[j]+(L[j+1]-L[j])*c,t); b=np.minimum(b,e)
        return t
    return f
# --- деталь существа: форма, основа цвета и слои (где, материал). post(цвет,rough,metal,glow)->то же: роспись поверх
def part(name,f,lo,hi,h,tris,base,*layers,flat=False,post=None,strips=None,seg=5):
    if strips: DIRECT[name]=(strips,seg)
    if isinstance(base,tuple): b0=base; base=lambda p: np.broadcast_to(C(*b0),p.shape).copy()
    def det(V,F,N,h):
        S.V,S.F,S.N,S.h,S.p=V,F,N,h,sym(V); D=np.zeros(len(V)); X=[]; S.c0=smooth(F,curve(V,F,N,25,h),2)*.22
        for m,(sh,pt) in layers: w=np.ones(len(V)) if m is None else np.clip(m(V),0,1); d,x=sh(w); D=D*(1-w)+d*w; X.append((w,pt,x))
        return D,X
    def col(V,N0,n,cv,c2,X):
        S.n0=N0; S.n=n; c=base(V); b=c; r=np.full(len(V),.7); m=np.zeros(len(V)); e=m.copy()
        for w,pt,x in X: q,r_,m_,e_=pt(b,x,cv*.7+c2*.12); c=mix(c,q,w); r=r+(r_-r)*w; m=m+(m_-m)*w; e=e+(e_-e)*w
        return post(V,c,r,m,e) if post else (c,r,m,e)
    return (name,f,lo,hi,h,h*3,tris,flat,det,col)
