# rig.py имя: ставит кости, привязывает к ним все детали и записывает движения из anim_<имя>.py
import bpy,sys,os,importlib,numpy as np
sys.path.insert(0,os.getcwd()); from mathutils import Matrix,Vector,Quaternion
N=sys.argv[1]; a=importlib.import_module('anim_'+N)
bpy.ops.wm.open_mainfile(filepath=N+'_painted.blend'); sc=bpy.context.scene
arm=bpy.data.armatures.new(N+'Rig'); rig=bpy.data.objects.new(N+'Rig',arm); sc.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='EDIT')
for n,(par,h,t) in a.BONES.items():
    b=arm.edit_bones.new(n); b.head=h; b.tail=t; b.align_roll(Vector((1,0,0)).cross(b.tail-b.head)); b.parent=arm.edit_bones[par] if par else None
bpy.ops.object.mode_set(mode='OBJECT')
names=list(a.BONES); H=np.array([a.BONES[n][1] for n in names]); T=np.array([a.BONES[n][2] for n in names])
def top4(W):
    k=np.argsort(-W,1)[:,4:]; W=W.copy(); np.put_along_axis(W,k,0,1); return W/W.sum(1,keepdims=True)
def verts(o): return np.array([v.co for v in o.data.vertices])
body=bpy.data.objects['Body']; V=verts(body)
E=np.array([e.vertices for e in body.data.edges])
W=a.weights(V,names,H,T)
try: HANDS=importlib.import_module(N+'2').HANDS      # кисти и когти целиком идут за костью кисти, даже если касаются бедра
except (ImportError,AttributeError): HANDS=None
def fix(V,W,names):
    W=a.fix(V,W,names)
    if HANDS:
        d=np.minimum(*HANDS(V))
        for q,s in (('HandL',1),('HandR',-1)): i=names.index(q); u=T[i]-H[i]; t=(V-H[i])@u/(u@u); g=np.array([n[-1]==q[-1] and n[:-1] in('Arm','Fore','Hand') for n in names]); m=np.where((W*g).sum(1)>.5,np.clip((.09-d)/.05,0,1),d<.035)*(V[:,0]*s>0); X=W*g+1e-9*(np.arange(len(names))==names.index('Fore'+q[-1])); X/=X.sum(1,keepdims=True); k=np.clip((t+.25)/.45,0,1)[:,None]; X=X*(1-k); X[:,i]+=k[:,0]; W=W*(1-m[:,None])+X*m[:,None]
    return W
up=lambda n: [n]+(up(a.BONES[n][0]) if a.BONES[n][0] else [])
def hop(p,q): x,y=up(p),up(q); k=next(i for i in x if i in y); return x.index(k)+y.index(k)
APART=getattr(a,'APART',lambda p,q: False); JOIN=getattr(a,'JOIN',lambda p,q: False); FAR=np.array([[(hop(p,q)>=5 or APART(p,q) or APART(q,p)) and not (JOIN(p,q) or JOIN(q,p)) for q in names] for p in names])      # кости, между которыми пять и больше суставов: их части тела просто соприкоснулись
def split(o,L):                # разрезаем слипшееся: кулак и бедро, пальцы двух лап
    import bmesh
    b=bmesh.new(); b.from_mesh(o.data); b.verts.ensure_lookup_table(); f=[f for f in b.faces if any(FAR[L[p.index],L[q.index]] for p in f.verts for q in f.verts)]
    if f:
        from collections import Counter; print('CUT',o.name,len(f),Counter('-'.join(sorted({names[L[p.index]] for p in g.verts})) for g in f).most_common(4)); bmesh.ops.delete(b,geom=f,context='FACES'); b.to_mesh(o.data)
    b.free()
L=fix(V,W,names).argmax(1); E=E[~FAR[L[E[:,0]],L[E[:,1]]]]; deg=np.maximum(np.bincount(E.ravel(),minlength=len(V)),1)[:,None]
for _ in range(a.SMOOTH):      # сглаживаем веса по сетке, чтобы сгибы не ломались
    S=np.zeros_like(W); np.add.at(S,E[:,0],W[E[:,1]]); np.add.at(S,E[:,1],W[E[:,0]]); W=.5*W+.5*S/deg
W=fix(V,W,names); W=np.where(FAR[W.argmax(1)],0,W); W=top4(W/W.sum(1,keepdims=True))      # соседняя, но чужая часть (кулак у бедра) не тянет за собой
def parts(o):                  # отдельные кусочки сетки
    p=np.arange(len(o.data.vertices)); e=np.array([e.vertices for e in o.data.edges])
    while True:
        q=p.copy(); m=np.minimum(p[e[:,0]],p[e[:,1]]); np.minimum.at(q,e[:,0],m); np.minimum.at(q,e[:,1],m)
        if (q==p).all(): return p
        p=q
for o in [o for o in bpy.data.objects if o.type=='MESH']:
    v=verts(o)
    if o is body: w=W
    else:                      # остальные детали: по ближайшей шкуре, а питомец решает, что с чем связать
        near=lambda q: np.array([W[np.argsort(((V-x)**2).sum(1))[:6]].mean(0) for x in q])
        w=top4(a.bind(o.name,v,near,np.unique(parts(o),return_inverse=True)[1],names))
    assert np.allclose(w.sum(1),1) and (w>0).sum(1).max()<=4
    for i,n in enumerate(names):
        g=o.vertex_groups.new(name=n)
        for j in np.nonzero(w[:,i]>1e-4)[0]: g.add([int(j)],float(w[j,i]),'REPLACE')
    split(o,w.argmax(1))
    m=o.modifiers.new('rig','ARMATURE'); m.object=rig; o.parent=rig
# движения: функция даёт поворот каждой кости относительно спокойной позы и сдвиг корня
sc.render.fps=a.FPS; rig.animation_data_create(); R={n:np.array(arm.bones[n].matrix_local.to_3x3()) for n in names}
for b in rig.pose.bones: b.rotation_mode='QUATERNION'
for act,(sec,f) in a.ANIMS.items():
    A=bpy.data.actions.new(act); A.use_fake_user=True; rig.animation_data.action=A; last={}
    for k in range(round(sec*a.FPS)+1):
        D,mv,*fall=f(k/a.FPS/sec); fall=fall[0] if fall else {}      # fall: кости, которые ещё и сдвигаются
        for n in names:
            par=a.BONES[n][0]; B=R[n].T@(D[par].T if par else np.eye(3))@D[n]@R[n]; q=Matrix(B).to_quaternion(); 
            if n in last and last[n].dot(q)<0: q.negate()
            last[n]=q; pb=rig.pose.bones[n]; pb.rotation_quaternion=q; pb.keyframe_insert('rotation_quaternion',frame=k)
            if n in getattr(a,'FALL',()): pb.location=Vector(R[n].T@D[par].T@fall.get(n,np.zeros(3))); pb.keyframe_insert('location',frame=k)
            if not par: pb.location=Vector(R[n].T@mv); pb.keyframe_insert('location',frame=k)
rig.animation_data.action=bpy.data.actions[next(iter(a.ANIMS))]; sc.frame_start=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(N+'_rigged.blend')); print('RIG',N,len(names),'bones',{x.name:tuple(x.frame_range) for x in bpy.data.actions})
