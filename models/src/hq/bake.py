# bake.py модуль [размер]: лёгкая игровая сетка и отпечаток подробной лепки в текстуры tex/имя_{color,normal,rough,metal,glow}.png
import bpy,sys,os,time,importlib,numpy as np; from hikit import *; from fast_simplification import simplify; from scipy.ndimage import distance_transform_edt
N=sys.argv[1]; Z=int(sys.argv[2]) if len(sys.argv)>2 else 1024; s=importlib.import_module(N); os.makedirs('tex',exist_ok=True); T=time.time()
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'
def obj(name,V,F,cols={}):
    me=bpy.data.meshes.new(name); me.vertices.add(len(V)); me.vertices.foreach_set('co',V.ravel().astype('f4')); me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.ravel().astype('i4')); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',np.arange(0,F.size,3,dtype='i4')); me.update(calc_edges=True); me.polygons.foreach_set('use_smooth',np.ones(len(F),bool))
    for k,v in cols.items(): a=me.color_attributes.new(k,'FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[v,np.ones(len(V))].astype('f4').ravel())
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); return o
def pick(*o):
    for x in bpy.context.selected_objects: x.select_set(False)
    for x in o: x.select_set(True)
    bpy.context.view_layer.objects.active=o[-1]
def emat(attr):
    m=bpy.data.materials.new('e'+attr); nt=m.node_tree; nt.nodes.clear(); o=nt.nodes.new('ShaderNodeOutputMaterial'); e=nt.nodes.new('ShaderNodeEmission'); a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name=attr; nt.links.new(a.outputs[0],e.inputs[0]); nt.links.new(e.outputs[0],o.inputs[0]); return m
Ec,Em=emat('c'),emat('m'); HI,LO=[],[]
for name,f,lo,hi,h,hl,tris,flat,det,col in s.PARTS:
    d=np.load(f'hi/{N}_{name}.npz'); HI.append(obj('H'+name,d['V'],d['F'],dict(c=d['c'],m=d['m'])))
    v,f_=d['L'],d['F']
    for _ in range(4):
        if len(f_)>tris*1.05: v,f_=simplify(v,f_,1-tris/len(f_),agg=4 if _==0 else 7)
    q=np.cross(v[f_[:,1]]-v[f_[:,0]],v[f_[:,2]]-v[f_[:,0]]); f_=f_[np.linalg.norm(q,axis=1)>1e-7]; u=np.unique(f_); o=obj(name,v[u],np.searchsorted(u,f_))
    if flat: pick(o); bpy.ops.object.shade_flat()
    LO.append(o); print(name,len(o.data.polygons),'%.0f с'%(time.time()-T),flush=True)
from charts import charts
OWN={}
for o in LO:
    me=o.data; V=np.array([v.co for v in me.vertices]); F=np.array([p.vertices for p in me.polygons]); own=OWN[o.name]=charts(V,F,most=getattr(s,'CUTS',{}).get(o.name,160)); E={}
    for f,t in enumerate(F.tolist()):
        for i in range(3): E.setdefault((min(t[i],t[(i+1)%3]),max(t[i],t[(i+1)%3])),[]).append(own[f])
    for e in me.edges: g=E[tuple(sorted(e.vertices))]; e.use_seam=bool(len(g)!=2 or g[0]!=g[1])
    pick(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.unwrap(method='ANGLE_BASED',margin=.001); bpy.ops.object.mode_set(mode='OBJECT'); print(o.name,'кусков',own.max()+1,'%.0f с'%(time.time()-T),flush=True)
pick(*LO); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.object.mode_set(mode='OBJECT')
for o in LO:       # каждому куску места по его площади; голове, глазам и зубам больше, скрытому низу меньше
    me=o.data; uv=np.empty(len(me.loops)*2); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,3,2); V=np.array([v.co for v in me.vertices]); F=np.array([p.vertices for p in me.polygons]); own=OWN[o.name]
    w=getattr(s,'DENSE',lambda n,p:np.ones(len(p)))(o.name,V[F].mean(1)); A3=np.linalg.norm(np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]),axis=1); q=uv[:,1]-uv[:,0]; r=uv[:,2]-uv[:,0]; A2=np.abs(q[:,0]*r[:,1]-q[:,1]*r[:,0])
    fix=0; S2=(q[:,0]*r[:,1]-q[:,1]*r[:,0])/2
    def over(t):   # какая доля куска лежит в несколько слоёв
        lo=t.reshape(-1,2).min(0); z=np.ptp(t.reshape(-1,2),axis=0).max()
        if z<=0 or not np.isfinite(z): return 1
        t=(t-lo)/z*60; g=np.zeros((61,61)); e1=t[:,1]-t[:,0]; e2=t[:,2]-t[:,0]; d=e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0]; py,px=np.mgrid[0:61,0:61]+.37
        for (o0,o1),u,v,w_ in zip(t[:,0],e1,e2,d):
            if abs(w_)<1e-9: continue
            x,y=px-o0,py-o1; a_=(x*v[1]-y*v[0])/w_; b_=(u[0]*y-u[1]*x)/w_; g+=(a_>0)&(b_>0)&(a_+b_<1)
        return (g>1).sum()/max((g>0).sum(),1)
    for i in range(own.max()+1):
        k=own==i
        if not k.any(): continue
        flip=min(np.clip(S2[k],0,None).sum(),np.clip(-S2[k],0,None).sum())/max(np.abs(S2[k]).sum(),1e-12)
        if not np.isfinite(flip) or flip>.01 or over(uv[k])>.02:   # развёртка легла внахлёст: берём просто вид сверху на кусок
            n_=np.cross(V[F[k,1]]-V[F[k,0]],V[F[k,2]]-V[F[k,0]]).sum(0); n_/=max(np.linalg.norm(n_),1e-9); u_=np.cross(n_,(0,0,1.) if abs(n_[2])<.9 else (1.,0,0)); u_/=np.linalg.norm(u_); uv[k]=V[F[k]]@np.stack([u_,np.cross(n_,u_)],1); fix+=1; t_=uv[k]; A2[k]=np.abs(np.cross(np.c_[t_[:,1]-t_[:,0],np.zeros(len(t_))],np.c_[t_[:,2]-t_[:,0],np.zeros(len(t_))])[:,2])
            if over(t_)>.05: print('  внахлёст',o.name,i,k.sum(),'%.2f'%over(t_),flush=True)
        ext=np.ptp(uv[k].reshape(-1,2),axis=0).max(); q_=np.argsort(A3[k]/np.maximum(A2[k],1e-12)); r_=(A3[k]/np.maximum(A2[k],1e-12))[q_]; m_=A3[k].sum()/max(A2[k].sum(),1e-12); r_=r_[min(np.searchsorted(np.cumsum(A3[k][q_]),A3[k].sum()*.75),len(r_)-1)]   # меряем по растянутым местам, иначе там будет мыло
        f=min(np.sqrt(min(max(r_,m_),m_*4)),np.linalg.norm(np.ptp(V[F[k]].reshape(-1,3),axis=0))/max(ext,1e-9))*w[k].mean(); uv[k]=uv[k]*f*.05
    me.uv_layers[0].data.foreach_set('uv',uv.ravel().astype('f4')); print(o.name,'выпрямлено кусков',fix)
import xatlas   # плотно укладываем куски в квадрат: ищем самый крупный масштаб, при котором всё ещё влезает
uv=[]; own=[]; n0=0
for o in LO: x=np.empty(len(o.data.loops)*2); o.data.uv_layers[0].data.foreach_get('uv',x); uv.append(x.reshape(-1,2)); own.append(np.repeat(OWN[o.name]+n0,3)); n0+=OWN[o.name].max()+1
uv=np.concatenate(uv); own=np.concatenate(own); _,first,idx=np.unique(np.c_[own,np.round(uv*1e5)],axis=0,return_index=True,return_inverse=True); idx=idx.ravel(); q=uv[first]
np.savez('pack.npz',uv=uv,own=own,q=q,idx=idx)
def pack(t,brute=False):
    a=xatlas.Atlas(); a.add_uv_mesh(q.astype('f4'),idx.reshape(-1,3).astype('u4')); p=xatlas.PackOptions(); p.resolution=Z; p.padding=3; p.texels_per_unit=t; p.bruteForce=brute; p.create_image=False; a.generate(pack_options=p); return a
e1=uv[1::3]-uv[::3]; e2=uv[2::3]-uv[::3]; area=np.abs(e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0]).sum()/2; t=Z*np.sqrt(.8/area)
for brute in (False,):
    while True:
        a=pack(t,brute)
        if a.atlas_count==1 and max(a.width,a.height)<=Z: break
        t*=.98
    print('укладка',round(t,1),'%.0f%%'%(100*a.utilization),'%.0f с'%(time.time()-T),flush=True)
vm,ix,nu=a[0]; wh=np.array([a.width,a.height]); assert len(ix)*3==len(uv); new=(nu*wh)[ix.ravel()]/Z; k=0; bad=new.max(1)*Z<1
X3=np.concatenate([np.array([v.co for v in o.data.vertices])[np.array([l.vertex_index for l in o.data.loops])] for o in LO]); part=np.repeat(np.arange(len(LO)),[len(o.data.loops) for o in LO])
from scipy.spatial import cKDTree   # вырожденные треугольники укладчик пропускает: ставим их точки на ближайшие соседние
for i in np.unique(part[bad]): g=np.nonzero((part==i)&~bad)[0]; h_=np.nonzero((part==i)&bad)[0]; new[h_]=new[g[cKDTree(X3[g]).query(X3[h_])[1]]]
for o in LO: m_=len(o.data.loops); o.data.uv_layers[0].data.foreach_set('uv',new[k:k+m_].ravel().astype('f4')); k+=m_
print('развёртка %.0f с'%(time.time()-T),flush=True)
def image(k,data=True): im=bpy.data.images.new(k,Z,Z,float_buffer=True,is_data=True); return im
def target(im):
    for o in LO:
        m=bpy.data.materials.new('t'); nt=m.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=im; nt.nodes.active=t; o.data.materials.clear(); o.data.materials.append(m)
def bake(k,kind,mat,spp):
    im=image(k); target(im); sc.cycles.samples=spp
    for i,(H,L) in enumerate(zip(HI,LO)):
        H.data.materials.clear(); H.data.materials.append(mat) if mat else None
        for x in HI: x.hide_render=(kind!='AO' and x is not H)
        for x in LO: x.hide_render=x is not L
        pick(H,L); e=.02 if L.name in('Eyes','Bone') else .07; bpy.ops.object.bake(type=kind,use_selected_to_active=True,cage_extrusion=e,max_ray_distance=e*2,margin=4,margin_type='EXTEND',use_clear=i==0,normal_space='TANGENT')
    a=np.empty(Z*Z*4,np.float32); im.pixels.foreach_get(a); return a.reshape(Z,Z,4)[::-1,:,:3].astype(float)
sc.world=bpy.data.worlds.new('w'); sc.world.light_settings.distance=.9
c=bake('color','EMIT',Ec,2); print('цвет %.0f с'%(time.time()-T),flush=True); m=bake('mask','EMIT',Em,2); n=bake('normal','NORMAL',None,2); print('рельеф %.0f с'%(time.time()-T),flush=True); ao=bake('ao','AO',None,24)[...,0]; print('тени %.0f с'%(time.time()-T),flush=True)
from PIL import Image
# поля между кусками заливаем соседним цветом, чтобы вдали не было тёмных швов
from PIL import ImageDraw
pm=Image.new('1',(Z,Z)); dr=ImageDraw.Draw(pm)
for o in LO:
    uv=np.empty(len(o.data.loops)*2); o.data.uv_layers[0].data.foreach_get('uv',uv); [dr.polygon([(x*Z-.5,(1-y)*Z-.5) for x,y in t],fill=1,outline=1) for t in uv.reshape(-1,3,2)]
W_=np.asarray(pm); dist,ix=distance_transform_edt(~W_,return_indices=True); far=(dist>12)[...,None]
fill=lambda x,flat: np.where(far,flat,x[ix[0],ix[1]])
c=fill(c,c[W_].mean(0)); m=fill(m,m[W_].mean(0)); n=fill(n,(.5,.5,1.)); ao=fill(ao[...,None],1.)[...,0]; print('занято %.0f%%'%(W_.mean()*100))
k=np.clip(1-(1-ao)*.75*(1-m[...,2]),0,1)[...,None]; c=c*(k*np.array([1,1,1])+(1-k)*np.array([.18,.08,.22])*k)
def save(x,k): Image.fromarray((np.clip(x,0,1)*255+.5).astype('uint8')).save(f'tex/{N}_{k}.png')
save(c,'color'); save(n,'normal'); [save(m[...,i],q) for i,q in enumerate(('rough','metal','glow'))]; save(ao,'ao')
mt=bpy.data.materials.new('PBR'); nt=mt.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); L=nt.links.new
def tex(k,data): t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.abspath(f'tex/{N}_{k}.png')); t.image.colorspace_settings.name='Non-Color' if data else 'sRGB'; return t.outputs[0]
q=tex('color',0); L(q,b.inputs['Base Color']); L(q,b.inputs['Emission Color']); L(tex('rough',1),b.inputs['Roughness']); L(tex('metal',1),b.inputs['Metallic']); mu=nt.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=2.2; L(tex('glow',1),mu.inputs[0]); L(mu.outputs[0],b.inputs['Emission Strength'])
nm=nt.nodes.new('ShaderNodeNormalMap'); L(tex('normal',1),nm.inputs['Color']); L(nm.outputs[0],b.inputs['Normal'])
for o in HI: bpy.data.objects.remove(o)
for o in LO: o.hide_render=False; o.data.materials.clear(); o.data.materials.append(mt)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(N+'_low.blend')); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(getattr(s,'NAME',N)+'_painted.blend'),copy=True); print('ТРЕУГОЛЬНИКОВ',sum(len(o.data.polygons) for o in LO),'%.0f с'%(time.time()-T))
