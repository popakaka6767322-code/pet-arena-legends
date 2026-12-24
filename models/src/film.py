# film.py имя азимут размер папка Движение=кадры ... (кадры через запятую, all или all/2): кладёт их в папка/Движение; земля едет назад при ходьбе
import bpy,sys,os,math,importlib; sys.path.insert(0,os.getcwd()); from mathutils import Vector
N,az,n,out=sys.argv[1:5]; a=importlib.import_module('anim_'+N); bpy.ops.wm.open_mainfile(filepath=N+'_rigged.blend'); sc=bpy.context.scene
rig=bpy.data.objects[N+'Rig']; cz,cd=getattr(a,'CAM',(2.6,21.5))
def nd(t,k): return next(x for x in t.nodes if x.type==k)
bpy.ops.mesh.primitive_plane_add(size=60); g=bpy.context.object; m=bpy.data.materials.new('g'); t=m.node_tree; b=nd(t,'BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value=.95
c=t.nodes.new('ShaderNodeTexChecker'); c.inputs['Scale'].default_value=1; c.inputs[1].default_value=(.13,.125,.14,1); c.inputs[2].default_value=(.10,.095,.11,1); mp=t.nodes.new('ShaderNodeMapping'); o=t.nodes.new('ShaderNodeTexCoord'); t.links.new(o.outputs['Object'],mp.inputs[0]); t.links.new(mp.outputs[0],c.inputs[0]); t.links.new(c.outputs[0],b.inputs['Base Color']); g.data.materials.append(m)
w=bpy.data.worlds.new('w'); sc.world=w; bg=nd(w.node_tree,'BACKGROUND'); bg.inputs[0].default_value=(.42,.52,.72,1); bg.inputs[1].default_value=.75
def sun(rot,e,col,ang): l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=col; l.angle=ang; o=bpy.data.objects.new('s',l); o.rotation_euler=[math.radians(x) for x in rot]; sc.collection.objects.link(o)
sun((48,0,-38),3.2,(1,.94,.84),.12); sun((60,0,150),1.0,(.8,.9,1),.3)
cam=bpy.data.cameras.new('c'); cam.lens=70; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
az=math.radians(float(az)); e=math.radians(10); p=Vector((0,.1,cz)); co.location=p+Vector((math.sin(az)*math.cos(e),-math.cos(az)*math.cos(e),math.sin(e)))*cd; co.rotation_euler=(p-co.location).to_track_quat('-Z','Y').to_euler()
[setattr(x.cycles,'emission_sampling','NONE') for x in bpy.data.materials]; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=6; sc.cycles.max_bounces=3; sc.cycles.use_denoising=True; sc.render.use_persistent_data=True; sc.view_settings.view_transform='Standard'
sc.render.resolution_x=int(n); sc.render.resolution_y=int(int(n)*.75)//2*2; sc.render.image_settings.file_format='PNG'
for spec in sys.argv[5:]:
    act,fr=spec.split('='); A=bpy.data.actions[act]; rig.animation_data.action=A; rig.animation_data.action_slot=A.slots[0]; end=int(A.frame_range[1]); os.makedirs(out+'/'+act,exist_ok=True)
    for f in (range(0,end+(act not in('Idle','Walk','Run')),int((fr+'/1').split('/')[1])) if fr[:3]=='all' else [int(x) for x in fr.split(',')]):
        o=f'{out}/{act}/{f:03d}.png'
        if os.path.exists(o): continue
        sc.frame_set(f); mp.inputs['Location'].default_value=(0,-a.SPEED.get(act,0)*f/a.FPS,0)
        sc.render.filepath=os.path.abspath(o); bpy.ops.render.render(write_still=True)
