# Рамки и значки интерфейса. Окно из картинки frame.png, остальное рисуется в тех же цветах.
import numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
S='/tmp/claude-0/s/360014489529/scratchpad/gui/art/'
rng=np.random.default_rng(5)
def lerp(a,b,t): return a+(b-a)*t
def save(n,rgb,a): Image.fromarray(np.dstack([rgb,a]).clip(0,255).astype('uint8'),'RGBA').save(S+'ui_'+n+'.png')
NAVY=np.array([20,22,36.])
# ---------- окно
f=np.asarray(Image.open(S+'frame.png').convert('RGB')).astype(float)
def bounds():
    m=f.max(-1)>26; ys,xs=np.where(nd.binary_opening(m,iterations=2)); return xs.min(),xs.max()+1,ys.min(),ys.max()+1
x0,x1,y0,y1=bounds(); print('рамка',x0,x1,y0,y1)
C,IN=124,238                       # угол в готовой картинке и в исходной
lab,_=nd.label(f.max(-1)<20); out=lab==lab[2,2]; alpha=255*nd.gaussian_filter((~nd.binary_dilation(out,iterations=1)).astype(float),1.2)
F=np.dstack([f,alpha])
# полосы между углами: средний цвет поперёк, поэтому тянутся без разводов
k=range(290,440)
top=F[y0-4:y0-4+IN,k].mean(1); bot=F[y1+4-IN:y1+4,k].mean(1); lef=F[k,x0-4:x0-4+IN].mean(0)
def tocenter(line,rev=False):   # внутренняя часть плавно уходит в цвет середины
    line=line[::-1].copy() if rev else line.copy(); n=len(line); t=np.clip((np.arange(n)-100)/60,0,1)[:,None]
    line[:,:3]=lerp(line[:,:3],NAVY,t); line[:,3:]=lerp(line[:,3:],255,np.clip(t*3,0,1)); return line[::-1] if rev else line
top,bot,lef=tocenter(top),tocenter(bot,True),tocenter(lef)
def corner(c,row,col):          # c: угол, лежащий вверху слева; row: полоса справа от него, col: полоса снизу
    n=len(c); y,x=np.mgrid[:n,:n]
    inside=np.clip((np.minimum(x,y)-108)/40,0,1)[...,None]
    c=c.copy(); c[...,:3]=lerp(c[...,:3],NAVY,inside); 
    tx=np.clip((x-(n-26))/24,0,1)[...,None]; ty=np.clip((y-(n-26))/24,0,1)[...,None]
    c=lerp(c,row[:,None,:],tx); c=lerp(c,col[None,:,:],ty*(1-tx)); return c
tl=corner(F[y0-4:y0-4+IN,x0-4:x0-4+IN],top,lef)
bl=corner(F[y1+4-IN:y1+4,x0-4:x0-4+IN][::-1],bot[::-1],lef)[::-1]
big=np.zeros((2*IN+16,2*IN+16,4)); big[...,:3]=NAVY; big[...,3]=255
big[:IN,:IN]=tl; big[:IN,-IN:]=tl[:,::-1]; big[-IN:,:IN]=bl; big[-IN:,-IN:]=bl[:,::-1]
big[:IN,IN:-IN]=top[:,None]; big[-IN:,IN:-IN]=bot[:,None]; big[IN:-IN,:IN]=lef[None]; big[IN:-IN,-IN:]=lef[None,::-1]
p=big.copy(); p[...,:3]*=p[...,3:]/255
w=np.dstack([np.asarray(Image.fromarray(p[...,i].astype('float32')).resize((256,256),Image.LANCZOS)) for i in range(4)])
w[...,:3]/=np.maximum(w[...,3:]/255,.02); save('window',w[...,:3],w[...,3])
# камень с верхней полосы
gem=F[y0-18:y0+82,462:562].copy(); print('камень',gem.shape)
g=f[y0-22:y0+88,457:567]; 
# ---------- золото для мелких рамок
RAMP=np.array([[46,28,16],[108,70,24],[176,122,42],[226,174,74],[255,226,150]],float)
def ramp(t):
    t=np.clip(t,0,1)*(len(RAMP)-1); i=np.minimum(t.astype(int),len(RAMP)-2); return lerp(RAMP[i],RAMP[i+1],(t-i)[...,None])
def shape(n,cut,ss=4):          # расстояние до края прямоугольника со срезанными углами, внутри плюс; в точках готовой картинки
    y,x=(np.mgrid[:n*ss,:n*ss]+.5)/ss; dx=np.minimum(x,n-x); dy=np.minimum(y,n-y)
    return np.minimum(np.minimum(dx,dy),(dx+dy-cut)/2**.5),dx,dy
def down(a,ss=4): n=a.shape[0]//ss; return a.reshape(n,ss,n,ss,-1).mean((1,3))
def comp(layers,n,ss=4):
    rgb=np.zeros((n*ss,n*ss,3)); a=np.zeros((n*ss,n*ss,1))
    for c,m in layers:
        m=np.clip(m,0,1)[...,None]; na=m+a*(1-m); rgb=np.where(na>0,(c*m+rgb*a*(1-m))/np.maximum(na,1e-6),rgb); a=na
    pre=down(rgb*a); aa=down(a); return pre/np.maximum(aa,1e-3),aa[...,0]*255
def bevel(d,a,b):               # валик между расстояниями a и b: светлее сверху, темнее снизу
    gy,gx=np.gradient(d); t=np.clip((d-a)/(b-a),0,1); s=np.cos(t*np.pi)   # +1 у внешнего края, -1 у внутреннего
    lit=.5+.42*(s*(gy*4)*.85+s*(gx*4)*.35); return ramp(lit*.92+.03)
def grain(n,ss=4,k=3): z=nd.gaussian_filter(rng.normal(size=(n*ss,n*ss)),k); return z/z.std()
# полосы между углами должны быть ровными: усредняем их вдоль края
def level(rgb,a,c):
    n=rgb.shape[0]; z=np.dstack([rgb*a[...,None]/255,a]); m=slice(c,n-c)
    z[:c,m]=z[:c,c:n-c].mean(1,keepdims=True); z[n-c:,m]=z[n-c:,c:n-c].mean(1,keepdims=True)
    z[m,:c]=z[m,:c].mean(0,keepdims=True); z[m,n-c:]=z[m,n-c:].mean(0,keepdims=True); z[m,m]=z[m,m].mean((0,1),keepdims=True)
    return z[...,:3]/np.maximum(z[...,3:]/255,.02),z[...,3]
INK=np.array([12,10,18.])
def full(c): return np.asarray(c,float)
# кнопка: корпус отдельно (красится игрой), оковка отдельно
n,c,cut=96,42,22
d,dx,dy=shape(n,cut)
y=(np.mgrid[:n*4,:n*4][0]+.5)/4
body=np.full(d.shape+(3,),235.); 
edge=np.exp(-((d-10.5)/2.2)**2); body+=((edge*np.where(y<n/2,1,-1))*np.array([[70]]))[...,None]*np.where(y[...,None]<n/2,.3,1.0)
save('body',*level(*comp([(body,(d-3)*4)],n),c))
gold=bevel(d,3,9.5); gn=grain(n); gold=gold*(1+.05*gn[...,None])
s=dx+dy                                             # уголок: золотая пластина вдоль среза
plate=np.clip((s-cut)*2,0,1)*np.clip((cut+15-s-np.abs(dx-dy)*.28)*1.5,0,1)*np.clip((d-3)*4,0,1)
pl=ramp(.62+.2*(1-(s-cut)/15)-.35*(y>n/2)+.05*gn); rim=np.exp(-((cut+15-s-np.abs(dx-dy)*.28)/1.6)**2)
ring=np.clip((d-3)*4,0,1)*np.clip((9.5-d)*4,0,1)
save('trim',*level(*comp([(full(INK),np.clip(d*4,0,1)*np.clip((11.5-d)*4,0,1)),(gold,ring),(full(INK),np.clip((s-cut)*2,0,1)*np.clip((cut+18-s-np.abs(dx-dy)*.28)*1.5,0,1)*np.clip((d-3)*4,0,1)),(pl,plate)],n),c))
# карточка: тёмная плита с тонкой бронзой
d,dx,dy=shape(n,18)
slab=np.array([33,35,54.])+np.exp(-((d-7)/2.5)**2)[...,None]*np.where(y[...,None]<n/2,16,-10)
br=bevel(d,2,5)*np.array([.78,.74,.8])
save('card',*level(*comp([(full(INK),np.clip(d*4,0,1)),(br,np.clip((d-2)*4,0,1)),(full(INK),np.clip((d-5)*4,0,1)),(slab,np.clip((d-6.5)*4,0,1))],n),c))
# углубление: место под существо, полоса здоровья
d,dx,dy=shape(n,14)
hole=np.array([10,11,20.])+np.clip((d-5)/22,0,1)[...,None]*np.array([12,13,22])
save('slot',*level(*comp([(bevel(d,1,4)*np.array([.62,.58,.66]),np.clip((d-1)*4,0,1)),(hole,np.clip((d-4)*4,0,1))],n),c))
# обводка: белая, красится игрой, со свечением
d,dx,dy=shape(n,18)
glow=np.clip(np.exp(-((d-4)/1.9)**4)+.42*np.exp(-(np.clip(d-4,0,99)/7)**1.3)*(d>3),0,1)*np.clip(d*2,0,1)
save('edge',*level(*comp([(full([255,255,255]),glow)],n),c))
# камень внутри окна: бледные грани, края сходятся
n=128; P=rng.uniform(0,n,(26,2)); yy,xx=np.mgrid[:n,:n]
best=np.full((n,n),1e9); second=best.copy(); who=np.zeros((n,n),int)
for i,(a,b) in enumerate(P):
    ax=np.abs(xx-a); ay=np.abs(yy-b); q=np.hypot(np.minimum(ax,n-ax),np.minimum(ay,n-ay))
    new=q<best; second=np.where(new,best,np.minimum(second,q)); who=np.where(new,i,who); best=np.where(new,q,best)
tone=rng.uniform(-1,1,26)[who]; sl=rng.uniform(-1,1,(26,2)); 
wx=(xx-P[who,0]+n/2)%n-n/2; wy=(yy-P[who,1]+n/2)%n-n/2
v=.5+.16*tone+.006*(wx*sl[who,0]+wy*sl[who,1]); seam=np.exp(-((second-best)/1.6)**2); v=np.clip(v-.45*seam+.3*np.exp(-((second-best-3)/1.5)**2),0,1)
save('stone',np.repeat((60+150*v)[...,None],3,-1),np.full((n,n),255.))
