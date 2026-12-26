# tome_ink.py: сияние, луч, пылинки, клякса и две крупные ловушки для книги-лавки. Белое красит сама игра. Круг и знаки рисует tome_ink.js
import numpy as np
from PIL import Image
from scipy import ndimage as nd
import os; A=os.path.dirname(os.path.abspath(__file__))+'/art/'
def white(a,name,l=None):
    a=np.clip(a,0,1); g=np.full(a.shape,255.) if l is None else np.clip(l,0,1)*255
    Image.fromarray(np.dstack([g,g,g,a*255]).round().astype('u1'),'RGBA').save(A+name+'.png')
n=256; y,x=np.mgrid[0:n,0:n]/(n-1)*2-1; r=np.hypot(x,y); an=np.arctan2(y,x)
white(np.clip(1-r,0,1)**1.7,'glow')
t=(1-y)/2                                       # луч: у низа узкий и яркий, кверху шире и гаснет
white(np.clip(1-np.abs(x)/(.06+.94*t),0,1)**.8*(1-t)**1.1*np.clip(t*12,0,1),'ray')
rnd=np.random.default_rng(5); d=np.zeros((n,n))
for _ in range(34):                             # пылинки ауры
    q=rnd.uniform(.12,.86)**.8; b=rnd.uniform(0,6.283); s=rnd.uniform(.018,.055); d=np.maximum(d,np.clip((s-np.hypot(x-q*np.cos(b),y-q*np.sin(b)))/.012,0,1)*rnd.uniform(.55,1))
white(d,'dust')
R=.72+sum(rnd.uniform(.03,.06)*np.cos(k*an+rnd.uniform(0,6.28)) for k in(2,3,5)); m=np.clip((R-r)/.02,0,1)
for bx,by,bs in((.80,-.62,.10),(-.78,.70,.075),(.62,.80,.055)): m=np.maximum(m,np.clip((bs-np.hypot(x-bx,y-by))/.02,0,1))
h=np.sqrt(np.clip(1-(r/np.maximum(R,.1))**2,0,1)); hl=np.clip(1-np.hypot((x+.26)/.24,(y+.34)/.15),0,1)
white(m,'blot',.42+.50*h+.5*hl**.7)
# крупные ловушки из листа значков
im=np.asarray(Image.open(A+'icons.png').convert('RGB')).astype(float); c0=np.median(im[:20].reshape(-1,3),0); d=np.abs(im-c0).max(-1)
def cell(i):
    y,x=i//4*256,i%4*256; c=im[y:y+256,x:x+256]; e=d[y:y+256,x:x+256]; lab,_=nd.label(e<9); E=set(np.unique(np.r_[lab[0],lab[-1],lab[:,0],lab[:,-1]]))-{0}
    b=nd.binary_opening(~np.isin(lab,list(E)),iterations=1); lab,k=nd.label(b); s=nd.sum(b,lab,range(1,k+1)); b=nd.binary_dilation(np.isin(lab,[j+1 for j in range(k) if s[j]>60]),iterations=2)
    a=np.clip(nd.gaussian_filter(b.astype(float),.8)*1.6-.3,0,1); return np.dstack([c/255,a])
im2=cell(12); L=(im2[...,:3]*[.3,.59,.11]).sum(-1); core=np.clip((im2[...,:3].max(-1)-im2[...,:3].min(-1)-.32)*3,0,1)
def sv(a,n): i=Image.fromarray((a*255).clip(0,255).astype('u1'),'RGBA'); i.crop(i.getbbox()).save(A+n)
def make(n,body,heart):
    t=np.clip(L*1.5,0,1)[...,None]; b=np.where(t<.5,np.array(body[0])+(np.array(body[1])-body[0])*t*2,np.array(body[1])+(np.array(body[2])-body[1])*(t*2-1))
    u=np.clip(L*1.25,0,1)[...,None]; h=np.where(u<.6,np.array(heart[0])*u/.6,np.array(heart[0])+(1-np.array(heart[0]))*(u-.6)/.4*.8); k=core[...,None]; sv(np.dstack([b*(1-k)+h*k,im2[...,3]]),n)
make('bigSilver.png',[(.06,.07,.1),(.55,.6,.68),(.97,.99,1)],[(.45,.75,1)]); make('bigGold.png',[(.12,.06,.02),(.78,.52,.16),(1,.93,.62)],[(1,.42,.12)])
