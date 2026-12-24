# aikit.py: общий конвейер для моделей из 3D-генератора. Описание существа лежит в c/<имя>.py (координаты там в клетках картинки: рост = 10).
import os,sys,importlib.util; D=os.path.dirname(os.path.abspath(__file__)); [sys.path.insert(0,p) for p in (D,D+'/../gen',D+'/../pets',D+'/../hq') if p not in sys.path]
import numpy as np; from math import *
A=lambda *a: np.array(a,float)
st=lambda a,b,x: (lambda t: t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def conf(n):
    if n[:2]=='p_': import propkit; m=propkit.prop(n[2:]); o=A(*m.OFF,0); m.to=lambda p: (np.asarray(p,float)-o)*m.K; m.back=lambda p: np.asarray(p,float)/m.K+o; return m   # предмет карты
    s=importlib.util.spec_from_file_location('c_'+n,f'{D}/c/{n}.py'); m=importlib.util.module_from_spec(s); s.loader.exec_module(m); o=A(*getattr(m,'OFF',(0,0)),0)
    m.to=lambda p: (np.asarray(p,float)-o)*m.K      # клетки картинки -> размеры модели, начало координат между лапами
    m.back=lambda p: np.asarray(p,float)/m.K+o; return m
class Ball:   # раздуваем область перед упрощением, чтобы ей досталось больше треугольников, потом возвращаем как было
    def __init__(s,c,r,k): s.c=A(*c); s.r=np.linspace(0,r*3,4000); s.g=s.r*(1+(k-1)*st(r*1.9,r*.6,s.r)); s.g=np.maximum.accumulate(s.g+np.arange(4000)*1e-7)
    def go(s,P,back=False): d=P-s.c; l=np.linalg.norm(d,axis=1); a,b=(s.g,s.r) if back else (s.r,s.g); m=np.where(l<a[-1],np.interp(l,a,b),l); return s.c+d*(m/np.maximum(l,1e-9))[:,None]
def pick(I,uv):   # билинейно
    h,w=I.shape[:2]; x=uv[:,0]*w-.5; y=uv[:,1]*h-.5; x0=np.floor(x).astype(int); y0=np.floor(y).astype(int); fx=(x-x0)[:,None]; fy=(y-y0)[:,None]; a=lambda i,j: I[np.clip(y0+j,0,h-1),np.clip(x0+i,0,w-1)]
    return (a(0,0)*(1-fx)+a(1,0)*fx)*(1-fy)+(a(0,1)*(1-fx)+a(1,1)*fx)*fy
def hsv(c): mx,mn=c.max(1),c.min(1); d=np.maximum(mx-mn,1e-6); r,g,b=c.T; h=np.where(mx==r,((g-b)/d)%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))*60; return h,d/np.maximum(mx,1e-6),mx
def paint(cf,p,n,c,mr):   # краски чуть ярче и сочнее; свечение там, где цвет попадает в оттенки GLOW: (оттенок от, до, насыщенность от, яркость от)
    h,s,v=hsv(c); g=np.zeros(len(c))
    for h0,h1,s0,v0 in cf.GLOW: q=(h-h0)%360; w=(h1-h0)%360; g=np.maximum(g,st(-6,2,np.where(q>180+w/2,q-360,q))*st(w+6,w-2,np.where(q>180+w/2,q-360,q))*st(s0-.1,s0+.1,s)*st(v0-.12,v0+.12,v))
    if hasattr(cf,'glow'): g=np.clip(cf.glow(cf.back(p),n,c,g,h,s,v),0,1)
    m=c.mean(1,keepdims=True); c=np.clip(m+(c-m)*getattr(cf,'SAT',1.12),0,1)**getattr(cf,'GAMMA',.88)
    c=c+(np.clip(c*1.25,0,1)-c)*g[:,None]*.6
    if hasattr(cf,'tint'): c=np.clip(cf.tint(cf.back(p),n,c,g),0,1)
    return c,np.stack([np.clip(mr[:,1],.3,1),mr[:,2]*getattr(cf,'METAL',1.),g],1)
