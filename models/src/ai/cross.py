# cross.py имя x,y,z x,y,z t...: разрезы поперёк оружия (клетки), точки цветом модели; круги 0.25/0.5/0.75
import sys,numpy as np; sys.path[:0]=['.','../gen']; from glb import load; from aikit import pick; from PIL import Image,ImageDraw
n=sys.argv[1]; a,b=[np.array([float(q) for q in s.split(',')]) for s in sys.argv[2:4]]; V,F,U,N,I=load(f'glb/{n}.glb'); V=(V-[0,0,V[:,2].min()])*(10/np.ptp(V[:,2])); p=V[F].mean(1); c=(pick(np.asarray(I['color'],np.float32)/255,U[F].mean(1))[:,:3]**.7*255).astype(np.uint8)
L=np.linalg.norm(b-a); u=(b-a)/L; e1=np.cross(u,[0,0,1]); e1/=np.linalg.norm(e1); e1*=np.sign(e1[1]) or 1; e2=np.cross(e1,u); e2*=np.sign(e2[2]); T=[float(t) for t in sys.argv[4:]]; S=360; O=Image.new('RGB',(S*len(T),S),'white')
for i,t in enumerate(T):
    q=p-a-u*(t*L); m=np.abs(q@u)<.05; x,y=q[m]@e1,q[m]@e2; im=np.full((S,S,3),255,np.uint8); X=(S/2+x*S/3).astype(int); Y=(S/2-y*S/3).astype(int); k=(X>1)&(X<S-2)&(Y>1)&(Y<S-2)
    for dx in (-1,0,1):
        for dy in (-1,0,1): im[Y[k]+dy,X[k]+dx]=c[m][k]
    im=Image.fromarray(im); d=ImageDraw.Draw(im)
    for r in (.25,.5,.75): d.ellipse([S/2-r*S/3,S/2-r*S/3,S/2+r*S/3,S/2+r*S/3],outline=(120,120,255))
    d.text((4,4),f't={t}',fill='red'); O.paste(im,(S*i,0))
print('вправо',e1.round(2),'вверх',e2.round(2)); O.save(f'view/x_{n}.png')
