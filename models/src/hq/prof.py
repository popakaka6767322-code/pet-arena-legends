# prof.py Имя высота...: профиль пола в шагах игры: луч вниз с заданной высоты вдоль z (спереди назад) и вдоль x
import bpy,sys,os,numpy as np; from mathutils.bvhtree import BVHTree; from mathutils import Vector; import runpy
T=runpy.run_path('../ai/c/props.py')['T']
for a in sys.argv[1:]:
    n,top=a.split(':'); top=float(top); bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(os.path.abspath(f'xp_{n}2_low.blend')) as (x,b): b.objects=['Body']
    me=b.objects[0].data; V=np.array([v.co for v in me.vertices]); V[:,2]-=V[:,2].min(); e=np.ptp(V,axis=0); p=T[n]; k=p['H']/e[2] if 'H' in p else p['W']/e[0]; V*=k; t=BVHTree.FromPolygons(V.tolist(),[q.vertices[:] for q in me.polygons]); h=np.abs(V).max(0)
    f=lambda x,y: (lambda r: f'{r[0].z:.1f}' if r[0] else '-')(t.ray_cast(Vector((-x,y,top)),Vector((0,0,-1))))
    print(n); print('  z:',' '.join(f'{z:.0f}={f(.05,z)}' for z in np.arange(-int(h[1]),int(h[1])+1))); print('  x:',' '.join(f'{x:.0f}={f(x,.05)}' for x in np.arange(-int(h[0]),int(h[0])+1)))
