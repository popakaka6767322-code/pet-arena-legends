# export_rig.py имя файл.fbx: модель с костями и движениями; проверка: открываем файл обратно и сравниваем позы с исходными
import bpy,sys,os,numpy as np
n,out=sys.argv[1],os.path.abspath(sys.argv[2])
def pose(rig,A,f):
    rig.animation_data.action=A; rig.animation_data.action_slot=A.slots[0]; bpy.context.scene.frame_set(f); dg=bpy.context.evaluated_depsgraph_get(); r={}
    for o in bpy.data.objects:
        if o.type=='MESH': e=o.evaluated_get(dg); m=e.data; v=np.empty(len(m.vertices)*3); m.vertices.foreach_get('co',v); M=np.array(e.matrix_world); r[o.name]=v.reshape(-1,3)@M[:3,:3].T+M[:3,3]
    return r
bpy.ops.wm.open_mainfile(filepath=n+'_rigged.blend'); rig=bpy.data.objects[n+'Rig']; F={A.name:int(A.frame_range[1]) for A in bpy.data.actions}
src={k:pose(rig,bpy.data.actions[k],e//3) for k,e in F.items()}; bones=len(rig.data.bones); rig.animation_data.action=bpy.data.actions['Idle']; bpy.context.scene.frame_set(0)
bpy.ops.export_scene.fbx(filepath=out,object_types={'MESH','ARMATURE'},path_mode='COPY',embed_textures=True,axis_forward='-Z',axis_up='Y',apply_scale_options='FBX_SCALE_ALL',add_leaf_bones=False,bake_anim=True,bake_anim_use_all_actions=True,bake_anim_use_nla_strips=False,bake_anim_simplify_factor=0,use_armature_deform_only=True,mesh_smooth_type='FACE')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps=30; bpy.ops.import_scene.fbx(filepath=out); rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
assert len(rig.data.bones)==bones and len([i for i in bpy.data.images if i.size[0]])==len(src['Idle'])
for k,e in F.items():
    A=next(x for x in bpy.data.actions if x.name.endswith('|'+k)); o0=int(round(A.frame_range[0])); got=pose(rig,A,o0+e//3); err=max(float(np.abs(got[m]-src[k][m]).max()) for m in src[k]); assert err<.02,(k,err); print('OK',k,'расхождение',round(err,4))
for o in bpy.data.objects:
    if o.type=='MESH': assert max(sum(g.weight>1e-4 for g in v.groups) for v in o.data.vertices)<=4
print('OK',n,bones,'bones',os.path.getsize(out))
