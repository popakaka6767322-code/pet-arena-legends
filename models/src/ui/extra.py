# мелкие значки тем же золотом и камень с рамки
import numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
S='/tmp/claude-0/s/360014489529/scratchpad/gui/art/'
RAMP=np.array([[46,28,16],[108,70,24],[176,122,42],[226,174,74],[255,226,150]],float)
def ramp(t): t=np.clip(t,0,1)*4; i=np.minimum(t.astype(int),3); return RAMP[i]+(RAMP[i+1]-RAMP[i])*(t-i)[...,None]
def emboss(draw,name,hue=None):
    N=1024; m=Image.new('L',(N,N)); draw(ImageDraw.Draw(m)); m=np.asarray(m)>127
    d=nd.distance_transform_edt(m); w=min(d.max(),60); h=np.minimum(d,w); h=nd.gaussian_filter(h,3); gy,gx=np.gradient(h)
    lit=.52+.42*(gy*.85+gx*.4); c=ramp(lit); 
    if hue is not None: l=c.max(-1,keepdims=True)/255; c=np.asarray(hue,float)*l*1.15
    o=nd.distance_transform_edt(~m); ink=np.clip((34-o)/6,0,1); a=np.clip(m+ink,0,1); body=np.clip(d/3,0,1)[...,None]
    rgb=c*body+np.array([14,11,18.])*(1-body); Image.fromarray(np.dstack([rgb,a*255]).clip(0,255).astype('uint8'),'RGBA').resize((128,128),Image.LANCZOS).save(S+name+'.png')
def cross(q):
    for s in (1,-1): q.line([(512-300,512-300*s),(512+300,512+300*s)],fill=255,width=150)
    for a,b in ((-1,-1),(1,-1),(-1,1),(1,1)): q.polygon([(512+a*300-90,512+b*300),(512+a*300,512+b*300-90),(512+a*300+90,512+b*300),(512+a*300,512+b*300+90)],fill=255)
def arrow(q): q.polygon([(150,420),(560,420),(560,230),(890,512),(560,794),(560,604),(150,604),(230,512)],fill=255)
def lock(q):
    q.rounded_rectangle((300,130,724,640),200,outline=255,width=92); q.polygon([(230,460),(794,460),(850,520),(850,840),(790,900),(234,900),(174,840),(174,520)],fill=255)
    q.ellipse((452,580,572,700),fill=0); q.polygon([(490,680),(534,680),(560,800),(464,800)],fill=0)
def check(q): q.line([(180,540),(420,770),(850,270)],fill=255,width=140,joint='curve')
def star(q):
    p=[]; 
    for i in range(10): r=430 if i%2==0 else 185; a=-np.pi/2+i*np.pi/5; p.append((512+r*np.cos(a),530+r*np.sin(a)))
    q.polygon(p,fill=255)
def up(q): q.polygon([(512,120),(900,560),(680,560),(680,900),(344,900),(344,560),(124,560)],fill=255)
emboss(up,'up',(255,250,240)); emboss(cross,'cross',(255,226,190)); emboss(arrow,'arrow'); emboss(lock,'lock',(170,174,200)); emboss(check,'check',(150,240,130)); emboss(star,'star')
f=Image.open(S+'frame.png').convert('RGB'); 
f.crop((440,30,590,180)).resize((600,600)).save(S+'gemlook.png')
