import bpy,numpy as np,sys,os,bmesh
sys.path.insert(0,os.getcwd()); import importlib; N=sys.argv[1]; s=importlib.import_module(N)
from skimage.measure import marching_cubes
from multiprocessing import get_context
FN={q[0]:q[1] for q in s.PARTS}
def run(a): return FN[a[0]](a[1])
POOL=get_context('fork').Pool(4)
def islands(bm):
    seen=set(); out=[]
    for f0 in bm.faces:
        if f0 in seen: continue
        st=[f0]; I={f0}
        while st:
            for e in st.pop().edges:
                for g in e.link_faces:
                    if g not in I: I.add(g); st.append(g)
        seen|=I; out.append(list(I))
    return out
def clean(bm,f):
    '''Roblox не рисует изнанку: закрываем дырки, разворачиваем грани наружу, убираем пустоты внутри.'''
    bmesh.ops.delete(bm,geom=[e for e in bm.edges if not e.link_faces],context='EDGES')
    bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if len(e.link_faces)==1],sides=0); bmesh.ops.triangulate(bm,faces=bm.faces)
    for I in islands(bm):
        bmesh.ops.recalc_face_normals(bm,faces=I); C=np.array([x.calc_center_median() for x in I]); M=np.array([x.normal for x in I])
        if np.sign(f(C+.012*M)-f(C-.012*M)).sum()<0: bmesh.ops.reverse_faces(bm,faces=I)
        if sum(x.verts[0].co.dot(x.verts[1].co.cross(x.verts[2].co)) for x in I)<0: bmesh.ops.delete(bm,geom=I,context='FACES')
def surf(name,f,lo,hi,h,tris,flat):
    ax=[np.arange(a,b+h,h) for a,b in zip(lo,hi)]
    g=np.stack(np.meshgrid(*ax,indexing='ij'),-1); v=np.concatenate(POOL.map(run,[(name,q) for q in np.array_split(g,16,axis=1)]),axis=1)
    V,F,_,_=marching_cubes(v,0,spacing=(h,)*3); V=V+np.array(lo)
    for _ in range(3):      # точная посадка на поверхность
        e=1e-3; G=np.stack([(f(V+e*np.eye(3)[i])-f(V-e*np.eye(3)[i]))/(2*e) for i in range(3)],-1)
        V=V-np.clip(f(V),-h/4,h/4)[:,None]*G/np.maximum((G**2).sum(-1,keepdims=True),.3)
    me=bpy.data.meshes.new('CR_'+N+'_'+name); me.from_pydata(V.tolist(),[],F[:,::-1].tolist()); me.validate(); ob=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(ob)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6)
    for I in islands(bm):      # выбрасываем оторванные крошки
        if len(I)<80: bmesh.ops.delete(bm,geom=I,context='FACES')
    bm.normal_update(); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    m=ob.modifiers.new('d','DECIMATE'); m.ratio=min(1,tris/len(me.polygons)); 
    bpy.context.view_layer.objects.active=ob; ob.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
    bm=bmesh.new(); bm.from_mesh(ob.data)
    for _ in range(12):     # складки после упрощения: разглаживаем только их
        vs={v for e in bm.edges if len(e.link_faces)==2 and e.calc_face_angle(0)>1.75 for v in e.verts}
        if flat or not vs: break
        bmesh.ops.smooth_vert(bm,verts=list(vs),factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
    bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=1e-4); clean(bm,f); bm.to_mesh(ob.data); bm.free()
    bpy.ops.object.shade_flat() if flat else bpy.ops.object.shade_smooth()
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.006); bpy.ops.object.mode_set(mode='OBJECT'); ob.select_set(False)
    c=bpy.data.collections.get('LOW') or bpy.data.collections.new('LOW')
    if c.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(c)
    bpy.context.collection.objects.unlink(ob); c.objects.link(ob); print(name,len(V),'->',len(ob.data.polygons)); return ob
bpy.ops.wm.read_factory_settings(use_empty=True)
for q in s.PARTS: surf(*q[:7])
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(N+'.blend'))
