# blender -b --factory-startup -P src/fx/fire_sim.py -- вид сторона_сетки сид папка. В игре blast 192 3 и lick 192 2, каждый считается минут 15; посмотреть на пробу хватит сетки 72.
# Огонь в объёме: сетка скоростей, жар и сажа. Взрыв раздувается, рвётся на клубы, остывает в дым. Кадры пишет в npz.
import sys,time,os,numpy as np
KIND,N,SEED,OUT=sys.argv[sys.argv.index('--')+1:][:4]; N=int(N); SEED=int(SEED); rng=np.random.default_rng(SEED)
F=np.float32; n3=(N,N,N); ax=(np.arange(N,dtype=F)+.5)/N; X=ax[:,None,None]; Y=ax[None,:,None]; Z=ax[None,None,:]
I,J,K=np.meshgrid(*(np.arange(N,dtype=F),)*3,indexing='ij')
kx=np.fft.fftfreq(N)[:,None,None].astype(F)*2*np.pi; ky=kx.reshape(1,N,1); kz=(np.fft.rfftfreq(N)*2*np.pi).astype(F)[None,None,:]; k2=kx*kx+ky*ky+kz*kz; k2[0,0,0]=1
def noise(scale,power=1.7,lo=2):   # гладкий случайный шум: волны не мельче scale
    w=np.fft.rfftn(rng.standard_normal(n3).astype(F)); k=np.sqrt(k2)*N/2/np.pi; w*=np.where((k>=lo)&(k<=scale),k**-power,0); q=np.fft.irfftn(w,s=n3).astype(F); return q/q.std()
def curl(scale,power=1.7):
    a,b,c=(noise(scale,power) for _ in range(3)); g=lambda f,x: (np.roll(f,-1,x)-np.roll(f,1,x))*.5
    u,v,w=g(c,1)-g(b,2),g(a,2)-g(c,0),g(b,0)-g(a,1); s=np.sqrt((u*u+v*v+w*w).mean()); return u/s,v/s,w/s
def corners(px,py,pz):
    px=np.clip(px,0,N-1.001); py=np.clip(py,0,N-1.001); pz=np.clip(pz,0,N-1.001); i=px.astype('i4'); j=py.astype('i4'); k=pz.astype('i4'); return (i*N+j)*N+k,px-i,py-j,pz-k
def take(f,c,lim=False):
    at,a,b,d=c; f=f.ravel(); q=[f[at+o] for o in (0,1,N,N+1,N*N,N*N+1,N*N+N,N*N+N+1)]
    x=(1-a)*((1-b)*((1-d)*q[0]+d*q[1])+b*((1-d)*q[2]+d*q[3]))+a*((1-b)*((1-d)*q[4]+d*q[5])+b*((1-d)*q[6]+d*q[7]))
    return (x,np.minimum.reduce(q),np.maximum.reduce(q)) if lim else x
def project(u,v,w,S):
    U,V,W=(np.fft.rfftn(q) for q in (u,v,w)); D=1j*(kx*U+ky*V+kz*W)-np.fft.rfftn(S); P=D/(-k2); U-=1j*kx*P; V-=1j*ky*P; W-=1j*kz*P
    return tuple(np.fft.irfftn(q,s=n3).astype(F) for q in (U,V,W))
g=lambda f,x: (np.roll(f,-1,x)-np.roll(f,1,x))*.5
def confine(u,v,w,e):
    a,b,c=g(w,1)-g(v,2),g(u,2)-g(w,0),g(v,0)-g(u,1); m=np.sqrt(a*a+b*b+c*c); x,y,z=(g(m,i) for i in range(3)); l=np.sqrt(x*x+y*y+z*z)+1e-5; x/=l;y/=l;z/=l
    return u+e*(y*c-z*b),v+e*(z*a-x*c),w+e*(x*b-y*a)
edge=np.minimum.reduce([np.minimum(X,1-X)+0*Y+0*Z,np.minimum(Y,1-Y)+0*X+0*Z,np.minimum(Z,1-Z)+0*X+0*Y]); wall=np.clip(edge/.06,0,1)**.5
T=np.zeros(n3,F); D=np.zeros(n3,F); u=v=w=np.zeros(n3,F); s=N/128
if KIND=='blast':      # клуб огня в воздухе: горячие сгустки разлетаются, рвутся, гаснут в дым
    SHOTS=[3,5,7,10,13,16,20,24,28,32,37,42,47,52,57,63]; CZ=.47; hot=[]
    for q in range(13):
        d=rng.standard_normal(3); d/=np.linalg.norm(d); far=.0 if q==0 else .05+.085*rng.random(); size=.075 if q==0 else .03+.03*rng.random()
        hot.append((d*far,size,rng.uniform(.8,1.1),d*rng.uniform(.5,1.5)))
    blob=[h*np.exp(-(((X-.5-o[0])**2+(Y-.5-o[1])**2+(Z-CZ-o[2])**2)/z/z)**2) for o,z,h,_ in hot]; base=np.clip(sum(blob),0,1.1)
    push=[sum(g_*v_[k] for g_,(_,_,_,v_) in zip(blob,hot)) for k in range(3)]; a,b,c=curl(24,.9); u,v,w=(q*1.4*s*np.clip(base*2,0,1) for q in (a,b,c))
    def force(i):
        global T,D,u,v,w
        on=np.clip((15-i)/8,0,1); flick=noise(16,.7,3); T=np.maximum(T,base*np.clip(.8+.5*flick,0,1.15)*on); D=np.maximum(D,base*.03*on)
        u,v,w=(q+on*(p_*.75+base*.55*noise(11,1))*s for q,p_ in zip((u,v,w),push)); return base*on*.17+np.clip(T,0,1)*.03*(i<22)
    LIFT,CONF=.055*s,.40*s; COOL=lambda i: .018; FADE=lambda i: .985 if i<36 else .945; SOOT=.42
elif KIND=='lick':     # вспышка пламени от земли: рваные языки вверх
    SHOTS=[5,8,11,14,18,22,26,30,34,38,42,46,50,54,58,63]
    spots=sum(h*np.exp(-(((X-.5-px)/r1)**2+((Y-.5-py)/r1)**2+((Z-.07)/.045)**2)**2) for px,py,r1,h in ((0,0,.15,1),(-.2,.05,.08,.85),(.21,-.04,.09,.9),(.05,.17,.09,.8),(-.06,-.17,.07,.8)))
    base=np.clip(spots,0,1); rough=noise(12,1.0); a,b,c=curl(24,1.0); u,v,w=(q*1.2*s for q in (a,b,c))
    def force(i):
        global T,D,w,u,v
        on=np.clip(i/3,0,1)*np.clip((34-i)/12,0,1); flick=noise(16,.7,3); T=np.maximum(T,base*np.clip(.8+.5*flick,0,1.15)*on); D=np.maximum(D,base*.03*on)
        w=w+base*on*(1.05+.8*flick)*s; u=u+base*on*.6*noise(10,1)*s; v=v+base*on*.6*noise(10,1)*s; return base*on*.15
    LIFT,CONF=.20*s,.40*s; COOL=lambda i: .024; FADE=lambda i: .955; SOOT=.22
t0=time.time(); frames=[]
def shot(T_,D_):   # камера вдоль Y. Глубина, жар и освещённый дым
    fire=np.clip(T_-.07,0,None); heat=fire**1.15; soot=D_; ka=(5.5*soot+3.2*np.clip(fire*1.6,0,1))*26/N*1.0
    sun=np.exp(-np.cumsum(soot[:,:,::-1],2)[:,:,::-1]*.075*128/N); side=np.exp(-np.cumsum(soot,0)*.05*128/N); lit=.22+.62*sun+.16*side
       # жар подсвечивает дым изнутри
    G=np.fft.irfftn(np.fft.rfftn(heat)*np.exp(-k2*(3.2*s)**2/2),s=n3).astype(F)
    tr=np.exp(-np.cumsum(ka,1)); tr=np.concatenate([np.ones((N,1,N),F),tr[:,:-1]],1); cut=tr*(1-np.exp(-ka)); A=cut.sum(1); part=np.clip(3.2*np.clip(fire*1.6,0,1)/(5.5*soot+3.2*np.clip(fire*1.6,0,1)+1e-4),0,1)
    Hh=(cut*(part*np.clip(heat*GAIN,0,1.3)+(1-part)*np.clip(G*.9,0,.35))).sum(1); Ss=(cut*(1-part)*lit).sum(1)
    return np.stack([q.T[::-1] for q in (A,Hh,Ss)]).astype(F)
GAIN=1.9
for i in range(1,SHOTS[-1]+1):
    S=force(i); w=w+LIFT*T-.004*D*s; u,v,w=confine(u,v,w,CONF); u,v,w=project(u,v,w,S); u*=wall;v*=wall;w*=wall
    c=corners(I-u,J-v,K-w); nu,nv,nw=(take(q,c) for q in (u,v,w)); back=corners(I+u,J+v,K+w); new=[]
    for q in (T,D):
        f,lo,hi=take(q,c,True); new.append(np.clip(f+.5*(q-take(f,back)),lo,hi))
    T,D=new; u,v,w=nu*.995,nv*.995,nw*.995
    drop=COOL(i)*(.35+1.1*T+.5*np.exp(-T*3)); made=np.minimum(T,drop); T=np.clip(T-drop,0,None); D=(D+made*SOOT)*FADE(i)
    if i in SHOTS: frames.append(np.concatenate([shot(T,D),shot(T.transpose(1,0,2),D.transpose(1,0,2))]))
    if i%12==0: print('SIM',KIND,i,f'{time.time()-t0:.0f} с, скорость {np.abs(u).max():.1f} {np.abs(w).max():.1f}, жар {T.max():.2f}, сажа {D.max():.2f}',flush=True)
os.makedirs(OUT,exist_ok=True); np.savez_compressed(f'{OUT}/{KIND}_{N}_{SEED}.npz',f=np.array(frames)); print('SIM готово',f'{time.time()-t0:.0f} с')
