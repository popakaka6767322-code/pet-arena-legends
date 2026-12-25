# probe.py: где по глубине (y) лежат части модели в клетках: probe.py имя x0,x1,z0,z1 ...
import sys,numpy as np; sys.path[:0]=['.','../gen']; from glb import load
n=sys.argv[1]; V=load(f'glb/{n}.glb')[0]; V=(V-[0,0,V[:,2].min()])*(10/np.ptp(V[:,2]))
for a in sys.argv[2:]:
    x0,x1,z0,z1=map(float,a.split(',')); m=(V[:,0]>x0)&(V[:,0]<x1)&(V[:,2]>z0)&(V[:,2]<z1); y=V[m,1]; h,e=np.histogram(y,np.arange(-4,4.1,.2)); print(n,a,'y:',' '.join(f'{e[i]+.1:.1f}:{h[i]}' for i in np.nonzero(h>len(y)*.01)[0]))
