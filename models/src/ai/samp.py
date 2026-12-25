import sys,numpy as np; sys.path[:0]=['.','../gen']; from glb import load; from aikit import hsv,pick
n=sys.argv[1]; V,F,U,N,I=load(f'glb/{n}.glb'); V=(V-[0,0,V[:,2].min()])*(10/np.ptp(V[:,2])); p=V[F].mean(1); c=pick(np.asarray(I['color'],np.float32)/255,U[F].mean(1))[:,:3]; h,s,v=hsv(c)
for a in sys.argv[2:]:
    y0,y1,z0,z1=map(float,a.split(',')); m=(p[:,1]>y0)&(p[:,1]<y1)&(p[:,2]>z0)&(p[:,2]<z1)&(h>22)&(h<62)&(s>.45); print(a,'золотого',(m.sum()/((p[:,1]>y0)&(p[:,1]<y1)&(p[:,2]>z0)&(p[:,2]<z1)).sum()).round(3),'h',np.percentile(h[m],[5,25,50,75,95]).round(),'s',np.percentile(s[m],[5,25,50,75,95]).round(2),'v',np.percentile(v[m],[5,25,50,75,95]).round(2))
