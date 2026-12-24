# tears.py имя ...: где сетка рвётся в движениях: рёбра, которые вытянулись больше чем втрое и заметно для роста существа
import bpy,sys,numpy as np
for N in sys.argv[1:]:
    bpy.ops.wm.open_mainfile(filepath=N+'_rigged.blend'); sc=bpy.context.scene; rig=bpy.data.objects[N+'Rig']; obs=[o for o in bpy.data.objects if o.type=='MESH']; R={o.name:np.array([v.co for v in o.data.vertices]) for o in obs}; E={o.name:np.array([e.vertices for e in o.data.edges]) for o in obs}
    H=max(r[:,2].max() for r in R.values())-min(r[:,2].min() for r in R.values()); names=[b.name for b in rig.data.bones]; rest={b.name:np.array(b.matrix_local.inverted()) for b in rig.data.bones}; Wt={}
    for o in obs:
        W=np.zeros((len(o.data.vertices),len(names)),'f4'); g=[names.index(x.name) for x in o.vertex_groups]
        for v in o.data.vertices:
            for x in v.groups: W[v.index,g[x.group]]=x.weight
        Wt[o.name]=W
    worst={}
    for A in bpy.data.actions:
        rig.animation_data.action=A; rig.animation_data.action_slot=A.slots[0]
        for f in np.linspace(0,A.frame_range[1],7).astype(int):
            sc.frame_set(int(f)); M=np.stack([np.array(rig.pose.bones[n].matrix)@rest[n] for n in names])
            for k,r in R.items():
                T=np.einsum('vb,bij->vij',Wt[k],M); v=np.einsum('vij,vj->vi',T[:,:3,:3],r)+T[:,:3,3]; e=E[k]; a=np.linalg.norm(r[e[:,0]]-r[e[:,1]],axis=1); b=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1); bad=(b-a>.035*H)&(b>2.2*a)
                for i in np.nonzero(bad)[0]:
                    c=tuple(np.round(r[e[i]].mean(0)/H*12).astype(int).tolist()); q=worst.setdefault((k,c),[0,0,'']); q[0]+=1
                    if b[i]-a[i]>q[1]: q[1:]=[round(float(b[i]-a[i]),2),f'{A.name}@{f}']
    L=sorted(worst.items(),key=lambda x:-x[1][1]); print('##',N,'рост',round(H,1),'мест',len(L)); [print('  ',k[0],tuple(round(float(x)*float(H)/12,1) for x in k[1]),*q) for k,q in L[:5]]
