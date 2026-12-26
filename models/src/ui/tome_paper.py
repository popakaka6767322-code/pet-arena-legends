# tome_paper.py: страницы книги-лавки, обрез листов и лист с выцветшими знаками, который перелистывается. Пишет в текущую папку. Знаки: сначала tome_ink.js
import os
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy.ndimage import gaussian_filter as G,zoom
W,H=1040,1184
def noise(seed,*oct):
    r=np.random.default_rng(seed); o=np.zeros((H,W))
    for s,a in oct:
        n=r.standard_normal((H//s+3,W//s+3)); n=zoom(n,(H/(n.shape[0]-2),W/(n.shape[1]-2)),order=3)[:H,:W]; o+=a*n
    return o
def page(name,base,edge,ink,seed,burn):
    n=noise(seed,(260,1),(90,.6),(30,.35),(9,.2),(3,.12)); n/=n.std()
    y,x=np.mgrid[0:H,0:W]; d=np.minimum(np.minimum(x,W-1-x),np.minimum(y,H-1-y))+n*9
    k=np.exp(-np.clip(d,0,None)/58)*burn; c=np.array(base)[None,None]*(1+.035*n[...,None]); c=c*(1-k[...,None])+np.array(edge)[None,None]*k[...,None]
    r=np.random.default_rng(seed+9)
    sp=np.zeros((H,W)); 
    for _ in range(26): sp[r.integers(0,H),r.integers(0,W)]=r.uniform(.3,1)
    sp=G(sp,5); c*=1-.10*(sp/sp.max())[...,None]
    im=Image.fromarray(np.clip(c,0,255).astype('uint8')).convert('RGB')
    S=2; l=Image.new('L',(W*S,H*S),0); g=ImageDraw.Draw(l); m=54*S
    a,b,p,q=m,m,W*S-m,H*S-m; cut=46*S
    def ring(o,w): g.line([(a+cut,b+o),(p-cut,b+o),(p-o,b+cut),(p-o,q-cut),(p-cut,q-o),(a+cut,q-o),(a+o,q-cut),(a+o,b+cut),(a+cut,b+o)],fill=255,width=w,joint='curve')
    ring(0,5*S); ring(11*S,2*S)
    for X,Y in((a+14*S,b+14*S),(p-14*S,b+14*S),(a+14*S,q-14*S),(p-14*S,q-14*S)):
        for R,f in((17*S,255),(10*S,0),(5*S,255)): g.polygon([(X,Y-R),(X+R,Y),(X,Y+R),(X-R,Y)],fill=f)
    l=l.resize((W,H),Image.LANCZOS); la=np.asarray(l)/255*(.62+.10*n).clip(.3,.9)
    c=np.asarray(im)*(1-la[...,None])+np.array(ink)[None,None]*la[...,None]
    Image.fromarray(np.clip(c,0,255).astype('uint8')).save(name)
page('page_l.png',(233,212,170),(126,82,40),(120,70,26),3,.85); page('page_r.png',(233,212,170),(126,82,40),(120,70,26),14,.85)
r=np.random.default_rng(1); e=np.repeat((r.uniform(.62,1,(256,1))),64,1)*(1+.05*r.standard_normal((256,64)))
Image.fromarray(np.clip(e[...,None]*np.array((214,186,138)),0,255).astype('uint8')).save('edge.png')
A=os.path.dirname(os.path.abspath(__file__))+'/art/'; p=Image.open('page_r.png'); im=Image.new('L',(W,H),0)
def put(n,x,y,s): t=Image.open(A+n+'.png').convert('RGBA').resize((s,s),Image.LANCZOS).getchannel('A'); im.paste(t,(int(x-s/2),int(y-s/2)),t)
put('ring',W/2,430,560)
for row in range(5):
    for k in range(13): put('rune%d'%r.integers(1,7),W/2+(k-6)*60+r.uniform(-4,4),800+row*66,34)
p.paste((104,62,26),(0,0),im.point(lambda v:int(v*.62))); p.save('sheet_tex.png')
