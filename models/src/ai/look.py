# look.py m.glb выход.png [поворот_градусы]: модель из генератора с четырёх сторон, с сеткой координат (рост = 10)
import sys,os; sys.path[:0]=[os.path.dirname(os.path.abspath(__file__))+'/../gen',os.path.dirname(os.path.abspath(__file__))]
import numpy as np,numba as nb; from glb import load; from PIL import Image,ImageDraw,ImageFont
@nb.njit(cache=True)
def ras(q,F,C,H,W):
    im=np.full((H,W,3),.80,np.float32); zb=np.full((H,W),1e9,np.float32)
    for i in range(len(F)):
        a,b,c=q[F[i,0]],q[F[i,1]],q[F[i,2]]; d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        x0=max(0,int(min(a[0],b[0],c[0]))); x1=min(W-1,int(max(a[0],b[0],c[0]))+1); y0=max(0,int(min(a[1],b[1],c[1]))); y1=min(H-1,int(max(a[1],b[1],c[1]))+1)
        if abs(d)<1e-9: continue
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):
                u=((x-a[0])*(c[1]-a[1])-(y-a[1])*(c[0]-a[0]))/d; v=((b[0]-a[0])*(y-a[1])-(b[1]-a[1])*(x-a[0]))/d
                if u<0 or v<0 or u+v>1: continue
                z=a[2]+(b[2]-a[2])*u+(c[2]-a[2])*v
                if z<zb[y,x]: zb[y,x]=z; im[y,x]=C[i]
    return im
def views(V,F,col,out,H=10.,S=620,names=('спереди','слева','сзади','3/4')):
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12; R=max(np.ptp(V[:,0]),np.ptp(V[:,1]),np.ptp(V[:,2]))*1.06; k=S/R; o=Image.new('RGB',(S*len(names),S)); f=ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf',13)
    for i,(nm,az) in enumerate(zip(names,(0,90,180,40))):      # спереди смотрим вдоль +y (морда к -y)
        t=np.radians(az); d=np.array([np.sin(t),-np.cos(t),0.]); r=np.array([np.cos(t),np.sin(t),0]); e=np.array([0,0,1.])
        if nm=='3/4': d=d*.94+e*.34; e=np.cross(d,r); e=e if e[2]>0 else -e
        zc=V[:,2].min()+R/2-R*.02 if nm!='3/4' else 0; c=(V[:,0].min()+V[:,0].max())/2*r[0]+(V[:,1].min()+V[:,1].max())/2*r[1]; h=V@e; zc=zc if nm!='3/4' else (h.min()+h.max())/2
        q=np.c_[S/2+(V@r-c)*k,S/2-(h-zc)*k,-(V@d)]; l=d*.6+e*.7+r*.3; l/=np.linalg.norm(l); sh=.35+.8*np.clip(np.abs(n@l),0,1)
        im=Image.fromarray((np.clip(ras(q,F,(np.clip(col**.75*1.25,0,1)*sh[:,None]).astype('f4'),S,S),0,1)*255).astype('u1')); g=ImageDraw.Draw(im,'RGBA')
        if nm!='3/4':
            st=H/10
            for a in range(-40,41):
                x=S/2+(a*st-c)*k; y=S/2-(a*st-zc)*k; w=(200,0,0,130) if a==0 else (0,0,0,70 if a%5==0 else 28)
                if 0<=x<S: g.line((x,0,x,S),fill=w); g.text((x+1,S-15),f'{a*st*(r[0]+r[1]):g}',fill=(160,0,0),font=f) if a%2==0 else 0
                if 0<=y<S: g.line((0,y,S,y),fill=w); g.text((1,y-14),f'{a*st:g}',fill=(0,0,160),font=f) if a%2==0 else 0
        g.text((S/2-20,4),nm,fill=(0,100,0),font=f); o.paste(im,(S*i,0))
    o.save(out); return o
def read(path,rot=0,H=10.):
    V,F,U,N,I=load(path); t=np.radians(rot); c,s=np.cos(t),np.sin(t); V=V@np.array([[c,-s,0],[s,c,0],[0,0,1]]).T; k=H/np.ptp(V[:,2]); V=(V-[0,0,V[:,2].min()])*k; return V,F,U,N,I
if __name__=='__main__':
    V,F,U,N,I=read(sys.argv[1],float(sys.argv[3]) if len(sys.argv)>3 else 0); c=np.asarray(I['color'],float)/255; h,w=c.shape[:2]; u=U[F].mean(1); col=c[np.clip((u[:,1]*h).astype(int),0,h-1),np.clip((u[:,0]*w).astype(int),0,w-1)]
    print('точек',len(V),'треугольников',len(F),'картинка',I['color'].size,'размер',np.ptp(V,axis=0).round(2),'x',V[:,0].min().round(2),V[:,0].max().round(2),'y',V[:,1].min().round(2),V[:,1].max().round(2)); views(V,F,col,sys.argv[2])
