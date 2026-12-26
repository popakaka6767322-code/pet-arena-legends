# sign_cuts.py папка_src/shared [имена...]: огромные головы, лапы и хвосты для своих ударов: вырезаны из моделей самих существ, цвета стихии в точках -> Props/Fx*.luau
# Ноль у пасти в суставе челюсти, у остального в месте среза. Вперёд -Z, вверх +Y, длина 10.
import sys,os; root,names=sys.argv[1],sys.argv[2:]; import bpy,bmesh; import scene_meshes as S; from scene_meshes import *
from mathutils.bvhtree import BVHTree; from mathutils import Vector,Matrix; from PIL import Image
H='/tmp/claude-0/s/360014489529/scratchpad/hq/'; FIRE=lambda k: F.hot(k); STONE=ramp([1.02,.98,.86],[.74,.7,.58],[.42,.4,.32],[.2,.19,.15],[.07,.065,.05]); BONE=ramp([1.05,.98,1.02],[.78,.7,.82],[.42,.34,.52],[.17,.11,.26],[.05,.02,.1])
def load(n):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(f'{H}x{n}_rigged.blend') as (a,b): b.objects=a.objects
    ob=[o for o in b.objects if o]; [bpy.context.scene.collection.objects.link(o) for o in ob]; rig=next(o for o in ob if o.type=='ARMATURE'); body=next(o for o in ob if o.type=='MESH' and len(o.vertex_groups)>5); return rig,body
def pix(n,p,k): return A(Image.open(f'{H}tex/x{n}2_{p}.png').convert('RGB').resize((k,k),Image.BOX))/255.
def cut(n,keep,col,tris=2200,jaw=None,turned=(0,0,0),long=10.,zero=None,glow=.3,dark=.0,own=.3,pose=None,collar=1.,place=None,edge=None,hot=None):
    # keep: кости. jaw: кости челюсти, тогда на выходе две детали. zero: кость, чей сустав станет нулём (иначе середина среза)
    rig,o=load(n)
    if pose:
        for k,(x,y,z) in pose.items(): p=rig.pose.bones[k]; p.rotation_mode='XYZ'; p.rotation_euler=[radians(v) for v in (x,y,z)]
        bpy.context.view_layer.update(); me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    else: me=o.data
    G={g.index:g.name for g in o.vertex_groups}; W=[{G[g.group]:g.weight for g in v.groups} for v in o.data.vertices]; V=A([v.co for v in me.vertices]); UV=np.zeros((len(V),2)); cnt=np.zeros(len(V)); uv=me.uv_layers.active.data
    for l,u in zip(me.loops,uv): UV[l.vertex_index]=u.uv
    im,gl=pix(n,'color',256),pix(n,'glow',256); at=lambda t: t[np.clip(((1-UV[:,1]%1)*256).astype(int),0,255),np.clip((UV[:,0]%1*256).astype(int),0,255)]; C,E=at(im),at(gl).max(1); L=C@A([.3,.6,.1]); lo,hi=np.percentile(L,(6,94)); L=np.clip((L-lo)/(hi-lo),0,1)
    me.calc_loop_triangles(); T=A([t.vertices for t in me.loop_triangles])
    def part(bones,zero_at):
        w=A([sum(x.get(b,0) for b in bones) for x in W]); f=T[(w[T]>.5).sum(1)>=2]; used=np.unique(f); re_=-np.ones(len(V),int); re_[used]=np.arange(len(used)); v,f=V[used],re_[f]
        bm=bmesh.new(); vs=[bm.verts.new(x) for x in v]; [bm.faces.new([vs[i] for i in t]) for t in f if len(set(t))==3 and not bm.faces.get([vs[i] for i in t])]; bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4)
        # только крупные куски
        left=set(bm.faces); best=[]
        while left:
            q=[left.pop()]; c=[q[0]]
            while q:
                for e in q.pop().edges:
                    for g in e.link_faces:
                        if g in left: left.discard(g); q.append(g); c.append(g)
            best.append(c)
        big=max(map(len,best)); bmesh.ops.delete(bm,geom=[g for c in best if len(c)<big*.04 for g in c],context='FACES'); bmesh.ops.delete(bm,geom=[x for x in bm.verts if not x.link_faces],context='VERTS')
        m=bpy.data.meshes.new('c'); bm.to_mesh(m); bm.free(); x=bpy.data.objects.new('c',m); bpy.context.scene.collection.objects.link(x); d=x.modifiers.new('d','DECIMATE'); k=tris*(.35 if jaw and bones is jaw else 1); d.ratio=min(1,k/max(1,len(m.polygons))); m=bpy.data.meshes.new_from_object(x.evaluated_get(bpy.context.evaluated_depsgraph_get())); m.calc_loop_triangles()
        P=A([q.co for q in m.vertices]); f=A([t.vertices for t in m.loop_triangles]); tree=BVHTree.FromPolygons(V.tolist(),T.tolist()); near=[tree.find_nearest(Vector(p)) for p in P]
        def lerp(X):
            out=[]
            for p,(q,_,i,_) in zip(P,near): a,b,c=V[T[i]]; w=1/(np.linalg.norm(A([a,b,c])-A(q),axis=1)+1e-4); w/=w.sum(); out.append(w@X[T[i]])
            return A(out)
        return P,f,lerp(L),lerp(E),lerp(C)
    sets=[(keep,)]+([(jaw,)] if jaw else []); R=[part(b,None) for b,in sets]
    if zero: z=A(rig.data.bones[zero].head_local)
    else:                      # середина среза: точки на границе
        P,f=R[0][:2]; e=np.sort(np.r_[f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]],1); u,c=np.unique(e,axis=0,return_counts=True); z=P[np.unique(u[c==1])].mean(0) if (c==1).any() else P.mean(0)
    game=lambda p: turn(np.c_[-(p-z)[:,0],(p-z)[:,2],(p-z)[:,1]],*turned); far=max(np.ptp(game(q[0]),0).max() for q in R[:1]); k=long/far; out=[]; spin=np.eye(3); shift=np.zeros(3); X=game(R[0][0])*k
    if place=='grip':          # оружие: хват в нуле, остриё вверх, лезвие вперёд
        w,v=np.linalg.eigh(np.cov(X.T)); up=v[:,2]; up=up*np.sign((X@up).max()+(X@up).min()); side=v[:,1]; side=side*np.sign((X@side).max()+(X@side).min()); spin=A([np.cross(up,-side),up,-side]).T
    elif place=='low': shift=-A([(X[:,0].min()+X[:,0].max())/2,X[:,1].min(),(X[:,2].min()+X[:,2].max())/2])
    elif place=='mid': shift=-(X.min(0)+X.max(0))/2
    for P,f,l,e,c in R:
        b,g=Mesh(),Mesh(); Q=(game(P)*k)@spin+shift; f=f[:,[0,2,1]]; 
        if edge is not None:   # лезвие раскалено: у клинка кромка, у молнии всё
            y=Q[:,1]; bin_=np.floor(y*1.2).astype(int); w=A([np.abs(Q[bin_==i,2]).max() for i in bin_]); e=np.where((y>1.5 if edge else np.abs(y)>1.1)&(np.abs(Q[:,2])>=w*edge),np.maximum(e,.55+.4*rd.random(len(y))),e)
        base=np.array([col((.6 if col is STONE else .72)-.6*x) for x in l]); base=base*(1-own)+c*own*1.25; hotc=np.array([(hot or col)(.28-.26*min(1,x*1.3)) for x in e])
        N=np.cross(Q[f[:,1]]-Q[f[:,0]],Q[f[:,2]]-Q[f[:,0]]); s=(N*(Q[f].mean(1)-Q.mean(0))).sum(); f=f if s>0 else f[:,::-1]
        for t in f:
            if e[t].mean()>glow: g.tri(*Q[t],hotc[t])
            else: b.tri(*Q[t],base[t]*(1-dark))
        # срез: внутри светится сила, наружу торчат осколки
        E_=np.r_[f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]; have={(a,b_) for a,b_ in E_}; nxt={a:b_ for a,b_ in E_ if (b_,a) not in have}; seen=set()
        for a0 in list(nxt):
            if a0 in seen: continue
            loop=[a0]; seen.add(a0)
            while nxt.get(loop[-1]) not in (None,*loop[:1]) and nxt[loop[-1]] not in seen: loop.append(nxt[loop[-1]]); seen.add(loop[-1])
            if len(loop)<3: continue
            q=Q[loop]; m=q.mean(0)
            for i in range(len(q)): g.tri(q[i],m,q[(i+1)%len(q)],np.array([(hot or col)(k) for k in (.62,.3,.62)]))
            wide=np.linalg.norm(q-m,axis=1).mean()
            if collar and wide>.8:
                n_=unit(sum(np.cross(q[i]-m,q[(i+1)%len(q)]-m) for i in range(len(q)))); n_=n_ if n_@(Q.mean(0)-m)<0 else -n_
                for i in range(0,len(q),max(1,len(q)//16)):
                    p=q[i]; r=unit(p-m); u=np.cross(n_,r); w=wide*rd.uniform(.12,.22); h=wide*rd.uniform(.35,.95)*collar; tip=p+n_*h+r*wide*rd.uniform(.0,.2); B=[p+u*w-n_*w*.4,p-u*w-n_*w*.4,p-r*w-n_*w*.4]
                    for x,y in ((0,1),(1,2),(2,0)): t=A([B[x],B[y],tip]); t=t if np.cross(t[1]-t[0],t[2]-t[0])@(t.mean(0)-A(B+[tip]).mean(0))>0 else t[::-1]; b.poly(t,col(rd.uniform(.35,.7)))
        out.append((b if b.t else None,g if g.t else Mesh()))
        if not out[-1][1].t: out[-1][1].both(A([[0,0,0],[.02,0,0],[0,.02,0]]),col(.1))
    return out
HEAD=['Neck','Head','EarL','EarR']; low=lambda s,*k: [x+s for x in k]; HAND=lambda s: low(s,'Hand','Fing','Tip','Thumb'); LEGS=[x+y+z for z in 'LR' for x in 'FB' for y in ('Up','Low','Foot','Paw')]; WINGS=[f'Wing{x}{y}' for x in 'ABC' for y in 'LR']; arm=lambda s: HAND(s)+['Fore'+s]
CUT=dict(
    # пасти: ноль в суставе челюсти
    Hydra=lambda: cut('hydra',['Neck','Head'],SEA,2000,['Jaw'],zero='Jaw'), Hound=lambda: cut('cerber',HEAD,VOID,2200,['Jaw'],collar=.45,zero='Jaw'), Skull=lambda: cut('bdragon',['Neck','Head'],BONE,2600,['Jaw'],zero='Jaw'), Saber=lambda: cut('saber',['Head','EarL','EarR'],WIND,2200,['Jaw'],zero='Jaw'),
    # головы и летуны: ноль в середине
    Goyle=lambda: cut('gargoyle',HEAD+['Jaw'],STONE,2200,hot=MOSS,place='mid'), Horse=lambda: cut('night',HEAD+['Jaw','Mane1','Mane2','ManeB1','Chest'],VOID,2600,place='mid'), Dragon=lambda: cut('qilin' if 0 else 'drake',['Spine','Chest','Neck','Head','Jaw','Hips',*WINGS,*['Tail%d'%i for i in range(1,6)]],GOLD,3600,long=14.,place='mid'),
    Bird=lambda: cut('thunder',['Hips','Spine','Chest','Neck','Head','Tail1','Tail2',*WINGS],WIND,3000,long=14.,turned=(-62,0,0),place='mid'), Raven=lambda: cut('thunder',['Hips','Spine','Chest','Neck','Head','Tail1','Tail2',*WINGS],VOID,1200,long=14.,turned=(-62,0,0),place='mid',own=.0), Turtle=lambda: cut('turtle',['Hips','Spine','Chest','Neck','Head','Jaw','Tail1','Tail2','Tail3','Tail4','ScapL','ScapR',*LEGS],SEA,3600,long=12.,place='mid'),
    # встают из земли или бьют сверху: ноль внизу
    Boar=lambda: cut('boar',HEAD+['Jaw'],MOSS,2400,turned=(62,0,0),place='low'), Stag=lambda: cut('stag',HEAD+['Jaw'],GOLD,2600,turned=(18,0,0),place='low'), OldFist=lambda: cut('golem',arm('R'),STONE,2000,hot=MOSS,glow=.12,own=.1,turned=(180,0,0),pose=dict(FingR=(75,0,0),TipR=(95,0,0),ThumbR=(35,0,0)),place='low'),
    Paw=lambda: cut('owl',low('L','FPaw','FFoot','FLow'),MOSS,1800,place='low'), Talon=lambda: cut('harpy',low('L','BPaw','BFoot','BLow'),WIND,1800,place='low'), Boot=lambda: cut('orc',low('L','BPaw','BFoot','BLow'),FIRE,1600,place='low'), SwampHand=lambda: cut('toad',arm('L'),MOSS,1700,turned=(180,0,0),place='low'), Claw=lambda: cut('were',arm('R'),VOID,1800,place='mid'),
    Tail=lambda: cut('fox',['TailE1','TailE2'],FIRE,900,place='low'), Shield=lambda: cut('skelet',HAND('L'),FIRE,1500,collar=0,turned=(0,-90,0),place='mid'),
    # оружие в огромной руке: хват в нуле, остриё вверх
    FlameSword=lambda: cut('demon',HAND('R'),FIRE,2200,edge=0.6,own=.12,glow=.1,zero='HandR',place='grip'), HolySword=lambda: cut('angel',HAND('R'),GOLD,2200,edge=0.62,own=.12,glow=.1,zero='HandR',place='grip'), Club=lambda: cut('oni',HAND('R'),FIRE,2200,own=.12,glow=.1,zero='HandR',place='grip'), GraveSword=lambda: cut('dknight',HAND('R'),VOID,1800,own=.12,glow=.1,zero='HandR',place='grip'), IceClub=lambda: cut('frost',HAND('R'),ICE,1800,own=.12,glow=.1,zero='HandR',place='grip'), Knife=lambda: cut('goblin',HAND('R'),FIRE,1200,own=.12,glow=.1,zero='HandR',place='grip'), Thunder=lambda: cut('titan',HAND('R'),GOLD,1800,edge=0,own=.12,glow=.1,zero='HandR',place='grip'),
    Sting=lambda: cut('manti',['Tail2','Tail3','Tail4','Tail5'],FIRE,1800,place='low'), FinTail=lambda: cut('rdrake',['Tail2','Tail3','Tail4','Tail5'],SEA,1800,turned=(-90,0,0),place='low'))
if __name__=='__main__':
    for k in names or list(CUT):
        s=sum(map(ord,k)); globals()['rd']=F.rd=np.random.default_rng(s); r=CUT[k]()
        for m,x in zip(r,('','Jaw')): F.write(root,{k+x:lambda m=m: m},'sign_cuts.py')
