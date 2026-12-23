import bpy,sys,numpy as np
n=sys.argv[1]; bpy.ops.wm.open_mainfile(filepath=n+'_rigged.blend'); r=bpy.data.objects[n+'Rig']
for A in bpy.data.actions:
    r.animation_data.action=A; r.animation_data.action_slot=A.slots[0]; w=(9,)
    for f in range(0,int(A.frame_range[1])+1,1):
        bpy.context.scene.frame_set(f); dg=bpy.context.evaluated_depsgraph_get()
        for o in bpy.data.objects:
            if o.type=='MESH':
                m=o.evaluated_get(dg).data; v=np.empty(len(m.vertices)*3); m.vertices.foreach_get('co',v); v=v.reshape(-1,3); j=v[:,2].argmin(); w=min(w,(round(float(v[j,2]),2),f,o.name,tuple(round(float(x),1) for x in o.data.vertices[int(j)].co)))
    print('LOWALL',A.name,w)
