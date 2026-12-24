# propsheet.py выход.jpg колонок имя...: лёгкие предметы с готовыми текстурами рядами, материалами как в игре
import bpy,sys,os,math,numpy as np; from mathutils import Vector
out,cols,*N=sys.argv[1:]; cols=int(cols); bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; S=7.; rows=-(-len(N)//cols)
for i,n in enumerate(N):
    with bpy.data.libraries.load(os.path.abspath(f'xp_{n}2_low.blend')) as (a,b): b.objects=['Body']
    o=b.objects[0]; sc.collection.objects.link(o); V=np.array([v.co for v in o.data.vertices]); lo,hi=V.min(0),V.max(0); k=6/max(np.linalg.norm((hi-lo)[:2]),(hi-lo)[2]*1.05); o.scale=(k,)*3; o.rotation_euler=(0,0,math.radians(28)); r,c=divmod(i,cols); o.location=(c*S,0,-r*S-lo[2]*k)
    bpy.ops.mesh.primitive_plane_add(size=1,location=(c*S,0,-r*S)); p=bpy.context.object; p.scale=(S*.94,S*.94,1); m=bpy.data.materials.new('g'); next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED').inputs['Base Color'].default_value=(.2,.22,.2,1); p.data.materials.append(m)
w=bpy.data.worlds.new('w'); sc.world=w; bg=next(x for x in w.node_tree.nodes if x.type=='BACKGROUND'); bg.inputs[0].default_value=(.42,.5,.68,1); bg.inputs[1].default_value=.75
def sun(rot,e,col): l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=col; l.angle=.08; o=bpy.data.objects.new('s',l); o.rotation_euler=[math.radians(a) for a in rot]; sc.collection.objects.link(o)
sun((50,0,-30),3.2,(1,.93,.82)); sun((62,0,160),1.4,(.7,.85,1))
cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=max(cols*S,rows*S)*1.0; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; e=math.radians(14); t=Vector(((cols-1)*S/2,0,-(rows-1)*S/2+S*.42)); co.location=t+Vector((0,-math.cos(e),math.sin(e)))*80; co.rotation_euler=(t-co.location).to_track_quat('-Z','Y').to_euler(); cam.clip_end=300
sc.render.engine='CYCLES'; sc.cycles.samples=10; sc.cycles.max_bounces=2; sc.cycles.use_denoising=True; sc.view_settings.view_transform='Standard'; sc.render.resolution_x=int(os.environ.get('PX',380))*cols; sc.render.resolution_y=int(sc.render.resolution_x*rows/cols); sc.render.image_settings.file_format='JPEG'; sc.render.filepath=os.path.abspath(out); bpy.ops.render.render(write_still=True)
