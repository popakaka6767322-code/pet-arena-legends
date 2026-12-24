# posts.py Имя:низ:верх: где столбы (срез по высоте, связные пятна): центр x z и размер в шагах игры
import bpy,sys,os,numpy as np,runpy; from scipy.ndimage import label,find_objects
T=runpy.run_path('../ai/c/props.py')['T']
for a in sys.argv[1:]:
    n,lo,hi=a.split(':'); lo,hi=float(lo),float(hi); bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(os.path.abspath(f'xp_{n}2_low.blend')) as (x,b): b.objects=['Body']
    me=b.objects[0].data; me.calc_loop_triangles(); V=np.array([v.co for v in me.vertices]); V[:,2]-=V[:,2].min(); e=np.ptp(V,axis=0); p=T[n]; V*=p['H']/e[2] if 'H' in p else p['W']/e[0]
    F=np.array([t.vertices for t in me.loop_triangles]); A,B,C=V[F[:,0]],V[F[:,1]],V[F[:,2]]; ar=np.linalg.norm(np.cross(B-A,C-A),axis=1); r=np.random.default_rng(0); i=r.choice(len(F),400000,p=ar/ar.sum()); u,v=r.random((2,len(i),1)); f=u+v>1; u=np.where(f,1-u,u); v=np.where(f,1-v,v); P=A[i]+u*(B[i]-A[i])+v*(C[i]-A[i]); P=P[(P[:,2]>lo)&(P[:,2]<hi)]; x,z=-P[:,0],P[:,1]
    G=np.zeros((160,160),bool); G[((x+20)*4).astype(int),((z+20)*4).astype(int)]=1; L,k=label(G,np.ones((3,3))); print(n,lo,hi,' '.join(f'({(s[0].start+s[0].stop)/8-20:.1f},{(s[1].start+s[1].stop)/8-20:.1f} {(s[0].stop-s[0].start)/4:.1f}x{(s[1].stop-s[1].start)/4:.1f})' for s in find_objects(L)))
