# stretch.py имя: где сетка сильнее всего тянется в движениях, уходит ли под землю, скользят ли лапы
import bpy,sys,numpy as np
N=sys.argv[1]; bpy.ops.wm.open_mainfile(filepath=N+'_rigged.blend'); sc=bpy.context.scene; rig=bpy.data.objects[N+'Rig']; step=int(sys.argv[2]) if len(sys.argv)>2 else 3
obs=[o for o in bpy.data.objects if o.type=='MESH']; rest={o.name:np.array([v.co for v in o.data.vertices]) for o in obs}; ed={o.name:np.array([e.vertices for e in o.data.edges]) for o in obs}
for A in bpy.data.actions:
    rig.animation_data.action=A; rig.animation_data.action_slot=A.slots[0]; worst={}
    for f in range(0,int(A.frame_range[1])+1,step):
        sc.frame_set(f); dg=bpy.context.evaluated_depsgraph_get()
        for o in obs:
            m=o.evaluated_get(dg).data; v=np.empty(len(m.vertices)*3); m.vertices.foreach_get('co',v); v=v.reshape(-1,3); e=ed[o.name]; r=rest[o.name]
            l0=np.linalg.norm(r[e[:,0]]-r[e[:,1]],axis=1); l=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1); x=(l-l0); i=np.argsort(-x)[:4]
            for j in i:
                if x[j]>.18: worst.setdefault((o.name,tuple(np.round(r[e[j,0]],1).tolist())),(f,round(float(l0[j]),2),round(float(l[j]),2)))
            if v[:,2].min()<-.06: worst[(o.name,'under')]=(f,round(float(v[:,2].min()),2),tuple(np.round(r[v[:,2].argmin()],1).tolist()))
    print('STR',A.name,len(worst)); [print('STR  ',k,x) for k,x in list(worst.items())[:14]]
