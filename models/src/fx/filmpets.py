# Продолжение world.py: снимает живых существ по кадрам записи rec.luau film. FILM=запись.json, OUT_DIR=папка, STEP=через сколько кадров
import OpenEXR,time; from bpy_extras.object_utils import world_to_camera_view as w2c; from PIL import Image
REC=json.load(open(os.environ['FILM'])); FR=REC['frames'][::int(os.environ.get('STEP',2))]; DIR=os.path.abspath(os.environ['OUT_DIR']); os.makedirs(DIR,exist_ok=True); LIVE=[]
for (sp,x,y,z,yaw,s) in J['pets']:
    full=sp; sp=sp.split('+')[0]; n=FILES[sp]; hg=float(re.search(r'height = ([\d.]+)',open(f'{G}Creatures/{sp}.luau').read())[1])
    with bpy.data.libraries.load(f'{H}x{n}_rigged.blend') as (a,b): b.objects=a.objects; names=list(a.actions); b.actions=a.actions
    ob=[o for o in b.objects if o]; [sc.collection.objects.link(o) for o in ob]; rig=next(o for o in ob if o.type=='ARMATURE'); parts=[o for o in ob if o.type=='MESH' and (o.parent==rig or any(m.type=='ARMATURE' for m in o.modifiers))]; top=max((o.matrix_world@v.co).z for o in parts for v in o.data.vertices)
    for o in ob: o.hide_render=True
    if not rig.animation_data: rig.animation_data_create()
    LIVE.append(dict(o=PUT[full,x,z],grown=GROWN[full],bones=[q.name for q in [rig.data.bones[x] for x in re.findall(r'\{ "(\w+)", \d+, -?[\d.]+, -?[\d.]+, -?[\d.]+ \}',open(f'{G}Creatures/{sp}.luau').read())]],mat=PUT[full,x,z].active_material,rig=rig,part=parts[0],s=hg/top,act=dict(zip(names,b.actions))))
from mathutils import Euler
SUN=np.array(Euler((math.radians(90-M[0][0]),0,math.radians(M[0][1]))).to_matrix()@Vector((0,0,1)))      # тень тоже входит в снимаемую область
def pose(L,p):
    x,y,z,yaw,clip,t=p; A=L['act'][clip]; ad=L['rig'].animation_data; ad.action=A; ad.action_slot=A.slots[0]; f=min(t*30,A.frame_range[1]); sc.frame_set(int(f),subframe=f%1); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(L['part'].evaluated_get(dg)); V=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',V); me.vertices.foreach_set('co',V*L['s']); me.materials.clear(); me.materials.append(L['mat']); old=L['o'].data; L['o'].data=me; L['o'].location=g2b(x,y,z); L['o'].rotation_euler=(0,0,yaw)
    if L['grown']:
        from mathutils import Matrix; k=L['o'].scale[0]; O=Matrix.LocRotScale(L['o'].location,L['o'].rotation_euler,L['o'].scale); R=L['rig'].evaluated_get(dg)
        for c,b,p0,a0 in L['grown']: M_=R.pose.bones[L['bones'][b]].matrix@L['rig'].data.bones[L['bones'][b]].matrix_local.inverted(); c.matrix_world=O@Matrix.Translation((M_@p0)*L['s'])@M_.to_3x3().to_4x4()@a0
    if old.users==0: bpy.data.meshes.remove(old)
    V=(V*L['s']*L['o'].scale[0]).reshape(-1,3); c,s=math.cos(yaw),math.sin(yaw); V=np.c_[V[:,0]*c-V[:,1]*s,V[:,0]*s+V[:,1]*c,V[:,2]]+np.array(g2b(x,y,z)); P=V[::max(1,len(V)//400)]; P=np.r_[P,P-SUN*(P[:,2:]/SUN[2])]; q=[w2c(sc,co,Vector(v)) for v in P]; return min(a.x for a in q),max(a.x for a in q),min(a.y for a in q),max(a.y for a in q)
vl=sc.view_layers[0]; vl.use_pass_z=True; sc.render.image_settings.media_type='MULTI_LAYER_IMAGE' if hasattr(sc.render.image_settings,'media_type') else sc.render.image_settings.media_type; sc.render.image_settings.file_format='OPEN_EXR_MULTILAYER'; sc.render.image_settings.color_depth='32'; sc.render.use_border=True; sc.render.use_crop_to_border=False
BASE=None; old=None; T0=time.time(); W_,H_=int(PX),int(PY)
def shot(k,box):
    sc.render.border_min_x,sc.render.border_max_x,sc.render.border_min_y,sc.render.border_max_y=box; f=f'{DIR}/t.exr'; sc.render.filepath=f; bpy.ops.render.render(write_still=True); ch={n:c for p in OpenEXR.File(f).parts for n,c in p.channels.items()}; a=next(c for n,c in ch.items() if 'Combined' in n).pixels; z=next(c for n,c in ch.items() if 'Depth' in n).pixels
    if z.ndim==3: z=z[...,0]
    c=np.clip(a[...,:3],0,1); c=np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055); return c,np.clip(z/200,0,1)
for k,f in enumerate(FR):
    B=[pose(L,p) for L,p in zip(LIVE,f['pets'])]; b=[min(q[0] for q in B)-.05,max(q[1] for q in B)+.05,min(q[2] for q in B)-.06,max(q[3] for q in B)+.04]; b[2]=max(b[2],-.05); box=[max(0,b[0]),min(1,b[1]),max(0,b[2]),min(1,b[3])]
    if k==0: BC,BZ=shot(k,(0,1,0,1)); BASE=(BC.copy(),BZ.copy()); last=box; c,z=BC,BZ
    else:
        u=[min(box[0],last[0]),max(box[1],last[1]),min(box[2],last[2]),max(box[3],last[3])]; last=box; a,d=shot(k,u); x0,x1,y0,y1=int(u[0]*W_)+1,int(u[1]*W_)-1,int((1-u[3])*H_)+1,int((1-u[2])*H_)-1; c,z=BC,BZ; c[y0:y1,x0:x1]=a[y0:y1,x0:x1]; z[y0:y1,x0:x1]=d[y0:y1,x0:x1]
    Image.fromarray((c*255+.5).astype('u1')).save(f'{DIR}/{k:03d}.jpg',quality=93); q=(z.astype('f8')*16777215).astype(np.int64); Image.fromarray(np.stack([q>>16,q>>8&255,q&255],-1).astype('u1')).save(f'{DIR}/{k:03d}_z.png',compress_level=1)
    if k in (0,3,10): print('кадр',k,'из',len(FR),f'{time.time()-T0:.0f} с',flush=True)
