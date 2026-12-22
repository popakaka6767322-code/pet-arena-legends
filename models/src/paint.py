# Снимаем координату каждой точки текстуры и считаем цвет формулой из файла питомца.
import bpy,numpy as np,sys,os,importlib; sys.path.insert(0,os.getcwd()); N=sys.argv[1]; s=importlib.import_module(N)
from PIL import Image
from multiprocessing import get_context
FN={q[0]:q[8] for q in s.PARTS}
def run(a): return FN[a[0]](a[1])
POOL=get_context('fork').Pool(4)
bpy.ops.wm.open_mainfile(filepath=N+'.blend'); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'
def bake(ob,n,kind):
    im=bpy.data.images.new(ob.name+kind,n,n,float_buffer=True,is_data=True); mt=bpy.data.materials.new('b'); nt=mt.node_tree; nt.nodes.clear()
    o=nt.nodes.new('ShaderNodeOutputMaterial'); t=nt.nodes.new('ShaderNodeTexImage'); t.image=im; nt.nodes.active=t; em=nt.nodes.new('ShaderNodeEmission'); g=nt.nodes.new('ShaderNodeNewGeometry')
    v=nt.nodes.new('ShaderNodeVectorMath'); v.operation='MULTIPLY_ADD'; v.inputs[1].default_value=(.1,)*3; v.inputs[2].default_value=(.5,)*3
    nt.links.new(g.outputs['Position'],v.inputs[0]); nt.links.new(v.outputs[0],em.inputs[0]); nt.links.new(em.outputs[0],o.inputs[0]); ob.data.materials.clear(); ob.data.materials.append(mt)
    for x in bpy.context.selected_objects: x.select_set(False)
    ob.select_set(True); bpy.context.view_layer.objects.active=ob; sc.cycles.samples=1 if kind=='EMIT' else 24
    bpy.ops.object.bake(type=kind,margin=8); a=np.empty(n*n*4,np.float32); im.pixels.foreach_get(a); return a.reshape(n,n,4)[...,:3].astype(float)
os.makedirs('tex',exist_ok=True)
for q in s.PARTS:
    name,n=q[0],q[7]; ob=bpy.data.objects[name]; pos=(bake(ob,n,'EMIT')-.5)*10
    c=np.concatenate(POOL.map(run,[(name,x) for x in np.array_split(pos,16)]))
    f='tex/%s_%s.png'%(N,name); Image.fromarray((np.clip(c,0,1)*255+.5).astype('uint8')[::-1]).save(f)
    mt=bpy.data.materials.new('CR_%s_%s'%(N,name)); nt=mt.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.abspath(f)); nt.links.new(t.outputs[0],b.inputs['Base Color'])
    b.inputs['Roughness'].default_value=q[9]
    if q[10]: nt.links.new(t.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=q[10]
    ob.data.materials.clear(); ob.data.materials.append(mt)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(N+'_painted.blend'))
