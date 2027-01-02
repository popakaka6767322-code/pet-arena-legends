# python src/fx/water_sim.py вид сид файл.npz : кадры воды для src/fx/fireart.py, нужен numpy. Виды: splash (столб от удара), surf (клуб пены), skin (кожа волны, повторяется без шва).
# Сотни тысяч капель летят по законам падения. Соседние капли вылетают почти одинаково, поэтому вода тянется плёнками и нитями, а потом рвётся.
# Каналы те же, что у огня: насколько видно, насколько бело, последний пустой. Цвет ставит Skin.fire.
import sys,numpy as np
KIND,SEED,OUT=sys.argv[1:4]; rng=np.random.default_rng(int(SEED)); N=256; M=320000
def waves(dim,low,high,count=26):   # гладкий шум от нескольких чисел, в среднем 0, разброс 1
    K=rng.normal(size=(count,dim)); K*=(rng.uniform(low,high,count)/np.linalg.norm(K,axis=1))[:,None]; F=rng.uniform(0,6.3,count); A=1/np.linalg.norm(K,axis=1)**.6; A/=np.sqrt((A*A).sum()/2)
    return lambda p: np.sin(p@K.T+F)@A
def soft(f,s):
    r=int(3*s)+1; k=np.exp(-np.arange(-r,r+1)**2/2/s/s); k/=k.sum(); f=np.apply_along_axis(lambda v: np.convolve(v,k,'same'),0,f); return np.apply_along_axis(lambda v: np.convolve(v,k,'same'),1,f)
def draw(x,y,w,s,thick):   # капли на картинку: плотность, сверху светлее, снизу в тени
    i=((1-y)*N).astype(int); j=(x*N).astype(int); ok=(i>=0)&(i<N)&(j>=0)&(j<N); D=np.bincount(i[ok]*N+j[ok],w[ok],N*N).reshape(N,N)
    fine=soft(D,s); wide=soft(D,s*4.5); A=1-np.exp(-fine*thick); up=np.roll(wide,3,0)-np.roll(wide,-3,0); grain=np.clip((fine-wide)/(wide+.25),-.8,1); light=.64+.20*(1-np.exp(-fine*thick*.3))+.42*grain-np.clip(up/(wide+.35)*.55,-.16,.20); return np.stack([A,np.clip(light,.05,1.1)*A,A*0])
if KIND=='skin':   # вода тянется вверх по волне: длинные пряди и кружево пены. Весь лист, края сходятся
    n=1024; ky,kx=np.meshgrid(np.fft.fftfreq(n)*n,np.fft.fftfreq(n)*n,indexing='ij')
    def cloth(sx,sy,power=1.5,lo=1.5):   # sx, sy: во сколько раз узор сжат поперёк и вдоль
        k=np.hypot(kx/sx,ky/sy); w=np.fft.fft2(rng.standard_normal((n,n)))*np.where(k>lo,np.maximum(k,1e-3)**-power,0)*np.exp(-(k/60)**2); q=np.fft.ifft2(w).real; return q/q.std()
    def bend(f,dx,dy): i,j=np.indices((n,n)); return f[(i+dy.astype(int))%n,(j+dx.astype(int))%n]
    wx,wy=cloth(1,1,2.2,.5)*16,cloth(1,1,2.2,.5)*16; strand=bend(np.exp(-np.abs(cloth(5,1,1.1))*2.6)*.6+np.exp(-np.abs(cloth(12,2,1.0))*2.4)*.4,wx,wy); lace=bend(np.exp(-np.abs(cloth(3,1.6,1.25))*7)+.8*np.exp(-np.abs(cloth(6,3,1.2))*7),wx*1.4,wy*1.4); where=1/(1+np.exp(-2.6*(cloth(1.5,.8,2.0,.7)-.35)))
    light=.20+.10*cloth(1.4,.7,2)+.36*strand+.62*np.clip(lace,0,1)*where; np.savez_compressed(OUT,f=np.stack([np.ones((n,n)),np.clip(light,.06,1),np.zeros((n,n))]).astype('f4')); print(KIND); sys.exit()
ring=rng.uniform(0,2*np.pi,M); lift=rng.random(M); late=rng.random(M)**1.4; P=np.stack([np.cos(ring)*1.0,np.sin(ring)*1.0,lift*1.6,late*1.3],1); frames=[]
if KIND=='splash':      # корона и столб: вылет почти вверх, у краёв ниже и шире
    core=rng.random(M)<.42; tilt=np.where(core,.06+.20*lift,.34+.55*lift**1.2); push=np.where(core,.98,.80-.22*lift)*(1+.19*waves(4,1.5,4)(P)+.17*waves(4,6,15)(P))*(1-.40*late); clot=np.exp(1.0*waves(4,8,26)(P)+.7*waves(4,26,60)(P)-.7); big=waves(4,9,24); odd=[waves(4,5,20) for _ in range(3)]; each=rng.normal(size=(M,3)); heavy=rng.random(M)**3
    for q in range(16):
        t=.055+q*.066; a=t-late*.20; live=a>0; a=np.clip(a,0,None); drag=(1-np.exp(-a*1.15))/1.15; rise=push*1.86*drag*np.cos(tilt)-2.35*a*a/2*(1+.22*big(P)); out=push*1.86*drag*np.sin(tilt)*(1+.5*a)+.05
        tear=.050*a**1.3; x=.5+np.cos(ring)*out*.95+tear*odd[0](P)+each[:,0]*.016*a*(1-heavy*.7); y=.05+rise+tear*odd[1](P)+each[:,1]*.016*a; depth=np.sin(ring); live&=(y>.035)
        w=(.55+.45*depth)*live*(.4+.8*heavy)*clot; frames.append(draw(x,y,w,.85+.75*q/15,.60*(1-.028*q)))
else:      # клуб пены: капли разлетаются из гребня во все стороны и оседают
    U=rng.normal(size=(M,3)); U/=np.linalg.norm(U,axis=1)[:,None]; r=rng.random(M)**.45; P=np.c_[U*r[:,None]*1.3,late]; puff=waves(4,2,6),waves(4,6,16); odd=[(waves(4,2,6),waves(4,7,22)) for _ in range(3)]; each=rng.normal(size=(M,3)); lump=.8*np.exp(.9*waves(4,5,14)(P)+.7*waves(4,16,40)(P)-.55)
    for q in range(16):
        t=.10+q*.06; grow=.10+.235*(1-np.exp(-t*2.6)); body=1+.24*puff[0](P)+.22*puff[1](P); tear=.030+.075*t; x,y=(.5+U[:,k]*r*grow*body+tear*.55*(odd[k][0](P)+.8*odd[k][1](P+np.array([0,0,0,t*1.5])))+each[:,k]*.010*t for k in (0,1)); y-=.10*t*t; frames.append(draw(x,y,lump,1.1+1.5*t,.42*(1-.045*q)))
np.savez_compressed(OUT,f=np.stack(frames).astype('f4')); print(KIND,np.stack(frames)[:,0].max((1,2)).round(2))
