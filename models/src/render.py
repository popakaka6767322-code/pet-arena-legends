import bpy,json,os,sys,math
from mathutils import Matrix,Vector
which,az,out,n,spp=sys.argv[1],float(sys.argv[2]),sys.argv[3],int(sys.argv[4]),int(sys.argv[5])
bpy.ops.wm.open_mainfile(filepath=which+'_painted.blend')
sc=bpy.context.scene
V=[o.matrix_world@v.co for o in bpy.data.objects if o.type=='MESH' for v in o.data.vertices]; LO=Vector([min(v[i] for v in V) for i in range(3)]); HI=Vector([max(v[i] for v in V) for i in range(3)])
def mat(col,r=.9):
    m=bpy.data.materials.new('g'); b=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=col; b.inputs['Roughness'].default_value=r; return m
bpy.ops.mesh.primitive_cylinder_add(vertices=96,radius=4.6,depth=.4,location=(0,.4,-.2)); g=bpy.context.object; g.data.materials.append(mat((.13,.12,.13,1)))
b=g.modifiers.new('b','BEVEL'); b.width=.12; b.segments=4
w=bpy.data.worlds.new('w'); sc.world=w; bg=next(x for x in w.node_tree.nodes if x.type=='BACKGROUND') if w.node_tree and any(x.type=='BACKGROUND' for x in w.node_tree.nodes) else None
if bg: bg.inputs[0].default_value=(.42,.52,.72,1); bg.inputs[1].default_value=.75
def sun(rot,e,col,ang): l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=col; l.angle=ang; o=bpy.data.objects.new('s',l); o.rotation_euler=[math.radians(a) for a in rot]; sc.collection.objects.link(o)
sun((48,0,-38),3.2,(1,.94,.84),.12); sun((60,0,150),1.0,(.8,.9,1),.3)
cam=bpy.data.cameras.new('c'); cam.lens=70; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
a=math.radians(az); e=math.radians(9); t=(LO+HI)/2; d=1.85*(HI-LO).length   # камера сама подбирает расстояние
co.location=t+Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))*d; co.rotation_euler=(t-co.location).to_track_quat('-Z','Y').to_euler()
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.view_settings.view_transform='Standard'
sc.render.resolution_x=sc.render.resolution_y=n; sc.render.filepath=os.path.abspath(out); sc.render.image_settings.file_format='PNG'; bpy.ops.render.render(write_still=True)
