# bake.py модуль [размер]: лёгкая игровая сетка и отпечаток подробной лепки в текстуры tex/имя_{color,normal,rough,metal,glow}.png
import bpy,sys,os,time,importlib,numpy as np; from hikit import *; from fast_simplification import simplify; from scipy.spatial import cKDTree; from scipy.ndimage import distance_transform_edt,median_filter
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
LO=[]; REST={}; CODE={}; FC={}
for name,f,lo,hi,h,hl,tris,flat,det,col in s.PARTS:
    d=np.load(f'hi/{N}_{name}.npz'); Q=getattr(s,'DIRECT',{}).get(name); k_=np.zeros(0,int); v=np.zeros((0,3)); f_=np.zeros((0,3),int)
    if f:
        v,f_=d['L'],d['F']; r_=(d['K'][f_]<0).all(1); f_=f_[r_]; nv=(d['K']<0).sum(); v=v[:nv]
        for _ in range(4):
            if len(f_)>tris*1.05: v,f_=simplify(v,f_,1-tris/len(f_),agg=4 if _==0 else 7)
        q=np.cross(v[f_[:,1]]-v[f_[:,0]],v[f_[:,2]]-v[f_[:,0]]); f_=f_[np.linalg.norm(q,axis=1)>1e-7]; u=np.unique(f_); v=v[u]; f_=np.searchsorted(u,f_)
    REST[name]=len(f_); k_=np.full(len(v),-1); g_=np.zeros(0,int)
    if Q: a_,b_,c_,g_=s.fast.lowstrips(*Q); f_=np.r_[f_,b_+len(v)]; v=np.r_[v,a_]; k_=np.r_[k_,c_]
    CODE[name]=k_; FC[name]=g_; o=obj(name,v,f_)
    if flat: pick(o); bpy.ops.object.shade_flat()
    LO.append(o); print(name,len(o.data.polygons),'%.0f с'%(time.time()-T),flush=True)
from charts import charts
OWN={}
for o in LO:
    me=o.data; V=np.array([v.co for v in me.vertices]); F=np.array([p.vertices for p in me.polygons]); R_=REST[o.name]; own=charts(V,F[:R_],most=getattr(s,'CUTS',{}).get(o.name,160)) if R_ else np.zeros(0,int); own=OWN[o.name]=np.r_[own,FC[o.name]+(own.max()+1 if R_ else 0)]; E={}
    for f,t in enumerate(F.tolist()):
        for i in range(3): E.setdefault((min(t[i],t[(i+1)%3]),max(t[i],t[(i+1)%3])),[]).append(own[f])
    for e in me.edges: g=E[tuple(sorted(e.vertices))]; e.use_seam=bool(len(g)!=2 or g[0]!=g[1])
    pick(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.unwrap(method='ANGLE_BASED',margin=.001); bpy.ops.object.mode_set(mode='OBJECT'); print(o.name,'кусков',own.max()+1,'%.0f с'%(time.time()-T),flush=True)
pick(*LO); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.object.mode_set(mode='OBJECT')
from mathutils.bvhtree import BVHTree; from mathutils import Vector
va=[np.array([v.co for v in o.data.vertices]) for o in LO]; fa=[np.array([p.vertices for p in o.data.polygons]) for o in LO]; of=np.r_[0,np.cumsum([len(v) for v in va])]; allv=np.concatenate(va); allf=np.concatenate([f+k for f,k in zip(fa,of)]); tree=BVHTree.FromPolygons(allv.tolist(),allf.tolist()); g=np.random.default_rng(1).normal(size=(28,3)); g/=np.linalg.norm(g,axis=1,keepdims=True)
fn=np.cross(allv[allf[:,1]]-allv[allf[:,0]],allv[allf[:,2]]-allv[allf[:,0]]); fn/=np.maximum(np.linalg.norm(fn,axis=1,keepdims=True),1e-12); fc=allv[allf].mean(1); SEE=np.zeros(len(allf))
for i,(c_,n_) in enumerate(zip(fc,fn)):
    for d_ in g[(g@n_)>.1]:
        if d_[2]>-.75 and tree.ray_cast(Vector(c_+n_*.004),Vector(d_))[0] is None: SEE[i]=1; break
SEE=dict(zip([o.name for o in LO],np.split(SEE,np.cumsum([len(f) for f in fa])[:-1]))); print('не видно',{k:round(float(1-v.mean()),2) for k,v in SEE.items()},'%.0f с'%(time.time()-T),flush=True)
for o in LO:       # каждому куску места по его площади; голове, глазам и зубам больше, скрытому низу меньше
    me=o.data; uv=np.empty(len(me.loops)*2); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,3,2); V=np.array([v.co for v in me.vertices]); F=np.array([p.vertices for p in me.polygons]); own=OWN[o.name]
    w=getattr(s,'DENSE',lambda n,p:np.ones(len(p)))(o.name,V[F].mean(1))*1.; A3=np.linalg.norm(np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]),axis=1); q=uv[:,1]-uv[:,0]; r=uv[:,2]-uv[:,0]; A2=np.abs(q[:,0]*r[:,1]-q[:,1]*r[:,0])
    sv=np.bincount(own,A3*SEE[o.name],own.max()+1)/np.maximum(np.bincount(own,A3,own.max()+1),1e-12); w=w if o.name in getattr(s,'GLOW',('Eyes',)) else w*np.where(sv[own]<.12,.22,1); fix=0; S2=(q[:,0]*r[:,1]-q[:,1]*r[:,0])/2
    def over(t):   # какая доля куска лежит в несколько слоёв
        lo=t.reshape(-1,2).min(0); z=np.ptp(t.reshape(-1,2),axis=0).max()
        if z<=0 or not np.isfinite(z): return 1
        t=(t-lo)/z*60; g=np.zeros((61,61)); e1=t[:,1]-t[:,0]; e2=t[:,2]-t[:,0]; d=e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0]; py,px=np.mgrid[0:61,0:61]+.37
        for (o0,o1),u,v,w_ in zip(t[:,0],e1,e2,d):
            if abs(w_)<1e-9: continue
            x,y=px-o0,py-o1; a_=(x*v[1]-y*v[0])/w_; b_=(u[0]*y-u[1]*x)/w_; g+=(a_>0)&(b_>0)&(a_+b_<1)
        return (g>1).sum()/max((g>0).sum(),1)
    def flat_(k): n_=np.cross(V[F[k,1]]-V[F[k,0]],V[F[k,2]]-V[F[k,0]]).sum(0); n_/=max(np.linalg.norm(n_),1e-9); u_=np.cross(n_,(0,0,1.) if abs(n_[2])<.9 else (1.,0,0)); u_/=np.linalg.norm(u_); t_=uv[k]=V[F[k]]@np.stack([u_,np.cross(n_,u_)],1); g_,h_=t_[:,1]-t_[:,0],t_[:,2]-t_[:,0]; A2[k]=np.abs(g_[:,0]*h_[:,1]-g_[:,1]*h_[:,0])
    for i in range(own.max()+1):
        k=own==i
        if not k.any(): continue
        flip=min(np.clip(S2[k],0,None).sum(),np.clip(-S2[k],0,None).sum())/max(np.abs(S2[k]).sum(),1e-12)
        if not np.isfinite(flip) or flip>.01 or over(uv[k])>.02:   # развёртка легла внахлёст: берём просто вид сверху на кусок
            flat_(k); fix+=1; t_=uv[k]
            if over(t_)>.05: print('  внахлёст',o.name,i,k.sum(),'%.2f'%over(t_),flush=True)
        def size():   # меряем по растянутым местам, иначе там будет мыло
            ext=np.ptp(uv[k].reshape(-1,2),axis=0).max(); q_=np.argsort(A3[k]/np.maximum(A2[k],1e-12)); r_=(A3[k]/np.maximum(A2[k],1e-12))[q_]; m_=A3[k].sum()/max(A2[k].sum(),1e-12); r_=r_[min(np.searchsorted(np.cumsum(A3[k][q_]),A3[k].sum()*.75),len(r_)-1)]; return min(np.sqrt(min(max(r_,m_),m_*4)),np.linalg.norm(np.ptp(V[F[k]].reshape(-1,3),axis=0))/max(ext,1e-9))
        f=size()
        if A2[k].sum()*f*f<.5*A3[k].sum(): flat_(k); fix+=1; f=size()   # один угол улетел далеко, остальное сжалось в точку
        uv[k]=np.nan_to_num(uv[k]*f)*.05*w[k].mean() if np.isfinite(f) else 0
        if not np.isfinite(uv[k]).all(): print('ПУСТО',o.name,i,k.sum(),f,w[k].mean())
    me.uv_layers[0].data.foreach_set('uv',uv.ravel().astype('f4')); print(o.name,'выпрямлено кусков',fix)
import packer   # плотно укладываем куски в квадрат
uv=[]; own=[]; n0=0
for o in LO: x=np.empty(len(o.data.loops)*2); o.data.uv_layers[0].data.foreach_get('uv',x); uv.append(x.reshape(-1,2)); own.append(np.repeat(OWN[o.name]+n0,3)); n0+=OWN[o.name].max()+1
uv=np.concatenate(uv); own=np.concatenate(own); np.savez('pack.npz',uv=uv,own=own); new,t,used=packer.pack(uv,own,Z); new=new/Z; print('укладка',round(t,1),'%.0f%%'%(100*used),'%.0f с'%(time.time()-T),flush=True)
k=0
for o in LO: m_=len(o.data.loops); o.data.uv_layers[0].data.foreach_set('uv',np.c_[new[k:k+m_,0],1-new[k:k+m_,1]].ravel().astype('f4')); k+=m_
print('развёртка %.0f с'%(time.time()-T),flush=True)
def target(im):
    for o in LO:
        m=bpy.data.materials.new('t'); nt=m.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=im; nt.nodes.active=t; o.data.materials.clear(); o.data.materials.append(m)
# отпечаток: для каждой точки картинки берём ближайшую точку подробной лепки, которая смотрит в ту же сторону
Y=Z*2; c=np.zeros((Y,Y,3)); m=c.copy(); n=np.zeros((Y,Y,3)); W_=np.zeros((Y,Y),bool); k=0   # вдвое подробнее, потом усредняем: края без лесенки
for o in LO:
    me=o.data; me.calc_tangents(); K=len(me.loops); g=lambda a,q=3: np.array([getattr(l,a)[:] for l in me.loops]); tn,nr=g('tangent'),g('normal'); sg=np.array([l.bitangent_sign for l in me.loops]); L=np.array([l.vertex_index for l in me.loops]); P=np.array([v.co for v in me.vertices])[L]
    t3=new[k:k+K].reshape(-1,3,2)*Y; k+=K; I_,B_=packer.texels(t3,Y); q=I_>=0; f=I_[q]*3; w_=B_[q][...,None]; at=lambda x: sum(x[f+i]*w_[:,i] for i in range(3)); d=np.load(f'hi/{N}_{o.name}.npz'); V,F_=d['V'],d['F']; Nh=d['n'] if 'n' in d.files else normals(V,F_)
    p_,n_,t_,s_=at(P),at(nr),at(tn),sg[f]; kl=CODE[o.name][L][f]*10.; n_/=np.maximum(np.linalg.norm(n_,axis=1,keepdims=True),1e-9); _,j=cKDTree(np.c_[V,d['K']*10.]).query(np.c_[p_,kl],k=6,workers=4); ok=(Nh[j]*n_[:,None]).sum(-1)>.05; j=j[np.arange(len(j)),np.argmax(ok,1)]
    c[q]=d['c'][j]; m[q]=d['m'][j]; h_=Nh[j]; t_=t_-(t_*n_).sum(1,keepdims=True)*n_; t_/=np.maximum(np.linalg.norm(t_,axis=1,keepdims=True),1e-9); b_=np.cross(n_,t_)*s_[:,None]; v_=np.stack([(h_*t_).sum(1),(h_*b_).sum(1),np.maximum((h_*n_).sum(1),.15)],1); n[q]=v_/np.linalg.norm(v_,axis=1,keepdims=True); W_|=q
half=lambda x: x.reshape(Z,2,Z,2,-1).sum((1,3)); cnt=half(W_*1.); c,m,n=[half(x*W_[...,None])/np.maximum(cnt,1) for x in (c,m,n)]; W_=cnt[...,0]>0; n=n/np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9)*.5+.5; n[~W_]=(.5,.5,1.)
print('отпечаток %.0f с'%(time.time()-T),flush=True)
sc.world=bpy.data.worlds.new('w'); sc.world.light_settings.distance=.9; im=bpy.data.images.new('ao',Y,Y,float_buffer=True,is_data=True); target(im); sc.cycles.samples=5; pick(*LO); bpy.ops.object.bake(type='AO',margin=4,margin_type='EXTEND',use_clear=True)
a=np.empty(Y*Y*4,np.float32); im.pixels.foreach_get(a); ao=half(median_filter(a.reshape(Y,Y,4)[::-1,:,0],5).astype(float))[...,0]/4; print('тени %.0f с'%(time.time()-T),flush=True)
from PIL import Image
# поля между кусками заливаем соседним цветом, чтобы вдали не было тёмных швов
dist,ix=distance_transform_edt(~W_,return_indices=True); far=(dist>12)[...,None]
fill=lambda x,flat: np.where(far,flat,x[ix[0],ix[1]])
c=fill(c,c[W_].mean(0)); m=fill(m,m[W_].mean(0)); n=fill(n,(.5,.5,1.)); ao=fill(ao[...,None],1.)[...,0]; print('занято %.0f%%'%(W_.mean()*100))
k=np.clip(1-(1-ao)*getattr(sys.modules[N],"AOK",.55)*(1-m[...,2]),0,1)[...,None]; c=c*(k*np.array([1,1,1])+(1-k)*np.array([.18,.08,.22])*k)
def save(x,k): Image.fromarray((np.clip(x,0,1)*255+.5).astype('uint8')).save(f'tex/{N}_{k}.png')
save(c,'color'); save(n,'normal'); [save(m[...,i],q) for i,q in enumerate(('rough','metal','glow'))]; save(ao,'ao')
mt=bpy.data.materials.new('PBR'); mt.cycles.emission_sampling='NONE'; nt=mt.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); L=nt.links.new
def tex(k,data): t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.abspath(f'tex/{N}_{k}.png')); t.image.colorspace_settings.name='Non-Color' if data else 'sRGB'; return t.outputs[0]
q=tex('color',0); L(q,b.inputs['Base Color']); L(q,b.inputs['Emission Color']); L(tex('rough',1),b.inputs['Roughness']); L(tex('metal',1),b.inputs['Metallic']); mu=nt.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=2.2; L(tex('glow',1),mu.inputs[0]); L(mu.outputs[0],b.inputs['Emission Strength'])
nm=nt.nodes.new('ShaderNodeNormalMap'); L(tex('normal',1),nm.inputs['Color']); L(nm.outputs[0],b.inputs['Normal'])
for o in LO: o.hide_render=False; o.data.materials.clear(); o.data.materials.append(mt)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(N+'_low.blend')); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(getattr(s,'NAME',N)+'_painted.blend'),copy=True); print('ТРЕУГОЛЬНИКОВ',sum(len(o.data.polygons) for o in LO),'%.0f с'%(time.time()-T))
