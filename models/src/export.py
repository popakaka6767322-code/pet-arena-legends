# Выгрузка в FBX и проверка: файл должен открыться обратно с теми же деталями и текстурами.
import bpy,sys,os
n,out=sys.argv[1],os.path.abspath(sys.argv[2])
bpy.ops.wm.open_mainfile(filepath=n+'_painted.blend'); src={o.name:len(o.data.polygons) for o in bpy.data.objects if o.type=='MESH'}
bpy.ops.export_scene.fbx(filepath=out,object_types={'MESH'},path_mode='COPY',embed_textures=True,axis_forward='-Z',axis_up='Y',apply_scale_options='FBX_SCALE_ALL')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=out)
got={o.name:len(o.data.polygons) for o in bpy.data.objects if o.type=='MESH'}
assert got==src,(src,got); assert all(o.data.uv_layers for o in bpy.data.objects); assert len([i for i in bpy.data.images if i.size[0]])==len(src); assert max(got.values())<=20000
print('OK',n,sum(got.values()),got)
