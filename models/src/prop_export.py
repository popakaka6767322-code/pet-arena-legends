# prop_export.py Имя выход.luau: постройка или растение для игры, цвет сразу по вершинам
import bpy,sys,bmesh,numpy as np; import props; from gamekit import *; from skimage.measure import marching_cubes
N,OUT=sys.argv[1:3]; parts,area,most=props.ALL[N]; P=[]; bpy.ops.wm.read_factory_settings(use_empty=True)
for f,col,lo,hi,h,tris,flat,glow in parts:
    if isinstance(f,tuple): V,F=f   # готовая сетка из блоков
    else:
        g=np.stack(np.meshgrid(*[np.arange(a,b+h,h) for a,b in zip(lo,hi)],indexing='ij'),-1); v=np.concatenate([f(x) for x in np.array_split(g,12)]); v=np.pad(v,1,constant_values=.5)
        V,F,_,_=marching_cubes(v,0); V=(V-1)*h+np.array(lo); F=F[:,::-1]
    me=bpy.data.meshes.new('m'); me.from_pydata(V.tolist(),[],F.tolist()); o=bpy.data.objects.new('m',me); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active=o
    if not isinstance(f,tuple): m=o.modifiers.new('d','DECIMATE'); m.ratio=min(1,tris/len(F)); m.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d')
    me=o.data; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=1e-4); bmesh.ops.triangulate(bm,faces=bm.faces); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if bm.calc_volume(signed=True)<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    bm.verts.index_update(); V=np.array([x.co for x in bm.verts]); F=np.array([[x.index for x in y.verts] for y in bm.faces]); n=len(V); k=np.zeros((n,4),int); w=np.zeros((n,4)); w[:,0]=1
    P.append(dict(V=V@C.T,F=F,K=np.clip(col(V),0,1),k=k,w=w,flat=flat,glow=bool(glow)))
body=sorted([p for p in P if not p['glow']],key=lambda p:p['flat']); M=[mesh('Body',body)]+[mesh('Glow',[p]) for p in P if p['glow']]; S=shapes(P,np.zeros((1,3)),area,most); top=max(p['V'][:,1].max() for p in P)
open(OUT,'w').write('\n'.join(['-- Собрано models/src/prop_export.py, руками не менять.','return {',f'\theight = {top:.2f},','\tbones = { { "Root", 0, 0, 0, 0 } },','\tmoving = {},','\tmeshes = {']+['\t\t'+lua(m)+',' for m in M]+['\t},','\tshapes = {']+['\t\t'+lua(x)+',' for x in S]+['\t},','}',''])); print('PROP',N,[m['tris'] for m in M],'фигур',len(S))
