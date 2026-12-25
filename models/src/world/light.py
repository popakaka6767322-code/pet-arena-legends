# light.py: свет обложки. Слева огонь, справа тень, небо тёмное с заревом
MODE=os.environ.get('MODE','cover'); cr.color_ramp.elements[0].color=(*[x**2.2 for x in (.62,.20,.16)],1); cr.color_ramp.elements[-1].color=(*[x**2.2 for x in (.05,.05,.13)],1); bg.inputs[1].default_value=.55
l.energy=1.1; l.color=(.75,.8,1); o.rotation_euler=(math.radians(35),0,math.radians(200))
def lamp(x,y,z,e,c,size,tx=0,ty=3,tz=0):
    q=bpy.data.lights.new('k','AREA'); q.energy=e; q.color=c; q.size=size; q=bpy.data.objects.new('k',q); q.location=g2b(x,y,z); q.rotation_euler=(g2b(tx,ty,tz)-q.location).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(q)
for q in list(sc.collection.objects):
    if q.name=='q': q.hide_render=True
for a in json.loads(os.environ['LAMPS']): lamp(*a)
# дымное небо
L=nt.links.new; no=nt.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=2.6; no.inputs['Detail'].default_value=7; no.inputs['Distortion'].default_value=.6; mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1,1,2.6); L(tc.outputs['Generated'],mp.inputs[0]); L(mp.outputs[0],no.inputs['Vector'])
rr=nt.nodes.new('ShaderNodeValToRGB'); rr.color_ramp.elements[0].position=.38; rr.color_ramp.elements[0].color=(.25,.25,.3,1); rr.color_ramp.elements[1].position=.68; rr.color_ramp.elements[1].color=(2.6,1.9,2.0,1); L(no.outputs[0],rr.inputs[0])
mu=nt.nodes.new('ShaderNodeMix'); mu.data_type='RGBA'; mu.blend_type='MULTIPLY'; mu.inputs[0].default_value=1; src=bg.inputs[0].links[0].from_socket; L(src,mu.inputs[6]); L(rr.outputs[0],mu.inputs[7])
# справа небо уходит в лиловый
sp=nt.nodes.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Generated'],sp.inputs[0]); r2=nt.nodes.new('ShaderNodeValToRGB'); r2.color_ramp.elements[0].position=.3; r2.color_ramp.elements[0].color=(.55,.45,2.2,1); r2.color_ramp.elements[1].position=.62; r2.color_ramp.elements[1].color=(1.25,.85,.6,1); mr=nt.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value=-.6; mr.inputs[2].default_value=.6; L(sp.outputs[0],mr.inputs[0]); L(mr.outputs[0],r2.inputs[0])
m2=nt.nodes.new('ShaderNodeMix'); m2.data_type='RGBA'; m2.blend_type='MULTIPLY'; m2.inputs[0].default_value=1; L(mu.outputs[2],m2.inputs[6]); L(r2.outputs[0],m2.inputs[7]); L(m2.outputs[2],bg.inputs[0])
