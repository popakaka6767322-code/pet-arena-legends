# side.py имя y0,y1,z0,z1 x1 x2 ...: продольные разрезы (вид сбоку, вперёд — влево), клетки, цвет модели
import sys,numpy as np; sys.path[:0]=['.','../gen']; from glb import load; from aikit import pick; from PIL import Image,ImageDraw
n=sys.argv[1]; y0,y1,z0,z1=[float(q) for q in sys.argv[2].split(',')]; V,F,U,N,I=load(f'glb/{n}.glb'); V=(V-[0,0,V[:,2].min()])*(10/np.ptp(V[:,2])); p=V[F].mean(1); c=(pick(np.asarray(I['color'],np.float32)/255,U[F].mean(1))[:,:3]**.7*255).astype(np.uint8); S=100; W,H=int((y1-y0)*S),int((z1-z0)*S); X=[float(q) for q in sys.argv[3:]]; O=Image.new('RGB',(W*len(X),H))
for i,x in enumerate(X):
    m=np.abs(p[:,0]-x)<.08; a=((p[m,1]-y0)*S).astype(int); b=((z1-p[m,2])*S).astype(int); k=(a>1)&(a<W-2)&(b>1)&(b<H-2); im=np.full((H,W,3),255,np.uint8)
    for d in (-1,0,1):
        for e in (-1,0,1): im[b[k]+d,a[k]+e]=c[m][k]
    im=Image.fromarray(im); d=ImageDraw.Draw(im)
    for q in range(int(np.ceil(y0)),int(y1)+1): d.line([((q-y0)*S,0),((q-y0)*S,H)],fill=(190,190,255)); d.text(((q-y0)*S+2,2),str(q),fill='red')
    for q in range(int(np.ceil(z0)),int(z1)+1): d.line([(0,(z1-q)*S),(W,(z1-q)*S)],fill=(190,190,255)); d.text((2,(z1-q)*S+2),str(q),fill='red')
    O.paste(im,(W*i,0))
O.save(f'view/s_{n}.png')
