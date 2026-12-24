# foot.py: где у предмета стоит плоть на разной высоте (для невидимых преград). Оси игры: x вправо, z назад.
import bpy,sys,os,numpy as np
for n in sys.argv[1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(os.path.abspath(f'xp_{n}2_low.blend')) as (a,b): b.objects=['Body']
    me=b.objects[0].data; me.calc_loop_triangles(); V=np.array([v.co for v in me.vertices]); T=np.array([t.vertices for t in me.loop_triangles]); A,B,C=V[T[:,0]],V[T[:,1]],V[T[:,2]]
    ar=np.linalg.norm(np.cross(B-A,C-A),axis=1); r=np.random.default_rng(0); i=r.choice(len(T),40000,p=ar/ar.sum()); u,v=r.random((2,40000,1)); f=u+v>1; u=np.where(f,1-u,u); v=np.where(f,1-v,v); P=A[i]+u*(B[i]-A[i])+v*(C[i]-A[i]); P=np.c_[-P[:,0],P[:,2],P[:,1]]
    print(n,np.round(P.min(0),1),np.round(P.max(0),1))
    for lo,hi in ((0.3,1),(1,2.5),(2.5,5),(5,8),(8,12)):
        q=P[(P[:,1]>lo)&(P[:,1]<hi)]
        if len(q)<60: continue
        a,b=np.percentile(q[:,[0,2]],(3,97),axis=0); h,_=np.histogram(q[:,0],10,(P[:,0].min(),P[:,0].max())); print(f'  {lo}-{hi}: x {a[0]:.1f}..{b[0]:.1f} z {a[1]:.1f}..{b[1]:.1f}',' '.join(str(int(9*k/max(h.max(),1))) for k in h))
