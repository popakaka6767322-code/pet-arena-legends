import sys,numpy as np,bpy
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=sys.argv[1]); M=[o for o in bpy.context.scene.objects if o.type=='MESH']
P=[];A=[];N=[]
for o in M:
    o.data.calc_loop_triangles()
    for t in o.data.loop_triangles: P.append(o.matrix_world@t.center); A.append(t.area); N.append(o.matrix_world.to_3x3()@t.normal)
P=np.array(P);A=np.array(A);N=np.array(N); lo,hi=P.min(0),P.max(0); z=(P[:,2]-lo[2])/(hi[2]-lo[2]); up=N[:,2]/np.linalg.norm(N,axis=1)>.9
print(hi-lo); h,_=np.histogram(z[up],20,(0,1),weights=A[up]); print(np.round(h/h.max(),2))
