# under.py x<имя>...: какие кости и на сколько уходят под землю
import bpy,sys,numpy as np
for N in sys.argv[1:]:
    bpy.ops.wm.open_mainfile(filepath=N+'_rigged.blend'); rig=bpy.data.objects[N+'Rig']; sc=bpy.context.scene; body=bpy.data.objects['Body']; names=[b.name for b in rig.data.bones]; rest=[np.array(b.matrix_local.inverted()) for b in rig.data.bones]; V=np.array([v.co for v in body.data.vertices]); W=np.zeros((len(V),len(names)),'f4'); g=[names.index(x.name) for x in body.vertex_groups]
    for v in body.data.vertices:
        for x in v.groups: W[v.index,g[x.group]]=x.weight
    B=W.argmax(1)
    for A in bpy.data.actions:
        rig.animation_data.action=A; rig.animation_data.action_slot=A.slots[0]; o={}
        for f in range(0,int(A.frame_range[1])+1,2):
            sc.frame_set(f); M=np.stack([np.array(rig.pose.bones[n].matrix)@r for n,r in zip(names,rest)]); T=np.einsum('vb,bij->vij',W,M); z=np.einsum('vj,vj->v',T[:,2,:3],V)+T[:,2,3]
            for b in np.unique(B[z<-.06]): q=z[B==b].min(); o[names[b]]=min(o.get(names[b],(0,0)),(round(float(q),2),f))
        if o: print(N,A.name,o)
