# prop_skin.py Имя папка_src/shared: предмет карты с текстурами для игры. Сетка и картинки в skins/Имя/1, 2, ... как у существ
import bpy,sys,os,numpy as np,base64; from PIL import Image; from codec import enc,pack; from gamekit import *; from aikit import conf; import packer; from mathutils.bvhtree import BVHTree; from mathutils import Vector
N,ROOT=sys.argv[1:3]; cf=conf('p_'+N); Z=cf.Z; SC=cf.HG/(10*cf.K); p=cf.P; SNOWY='Altar Portal Fountain Stall HouseRed HouseBlue Lamp Banner TrialTower Cart Oak Pine Bush Rocks Ruin Column'.split()
bpy.ops.wm.open_mainfile(filepath=f'xp_{N}2_low.blend'); me=bpy.data.objects['Body'].data; V=np.array([v.co for v in me.vertices]); V[:,2]-=V[:,2].min(); F=np.array([q.vertices for q in me.polygons]); uv=np.array([l.uv for l in me.uv_layers[0].data]); uv[:,1]=1-uv[:,1]; L=F.ravel(); H=V[:,2].max()
img=lambda k,z,m='RGB': np.asarray(Image.open(f'tex/xp_{N}2_{k}.png').convert(m).resize((z,z),Image.BOX),float)
im=img('color',Z)/255; c=im[np.clip((uv[:,1]*Z).astype(int),0,Z-1),np.clip((uv[:,0]*Z).astype(int),0,Z-1)]; K=np.zeros((len(V),3)); cnt=np.zeros(len(V)); np.add.at(K,L,c); np.add.at(cnt,L,1); K/=np.maximum(cnt,1)[:,None]
snow=None
if N in SNOWY:       # снег ложится на то, что смотрит вверх и ничем не накрыто
    h=Z//2; me.calc_tangents(); g=lambda a: np.array([getattr(l,a)[:] for l in me.loops]); tn,nr=g('tangent'),g('normal'); sg=np.array([l.bitangent_sign for l in me.loops]); I_,B_=packer.texels(uv.reshape(-1,3,2)*h,h); q=I_>=0; f=I_[q]*3; w=B_[q][...,None]; at=lambda x: sum(x[f+i]*w[:,i] for i in range(3)); n_,t_=at(nr),at(tn); b_=np.cross(n_,t_)*sg[f][:,None]; nm=img('normal',h)[q]/127.5-1; up=(t_*nm[:,:1]+b_*nm[:,1:2]+n_*nm[:,2:]); up=up[:,2]/np.maximum(np.linalg.norm(up,axis=1),1e-6); P_=at(V[L])
    tree=BVHTree.FromPolygons(V.tolist(),F.tolist()); sky=np.ones(len(P_)); r=np.random.default_rng(1).normal(size=(5,3))*.25; r[:,2]=1
    for i in np.nonzero(up>.3)[0]: sky[i]=sum(tree.ray_cast(Vector(P_[i]+n_[i]*.03),Vector(d))[0] is None for d in r)/5
    from scipy.ndimage import distance_transform_edt,gaussian_filter
    s=np.zeros((h,h)); s[q]=np.clip((up-.42)/.3,0,1)*sky; ix=distance_transform_edt(~q,return_indices=True)[1]; s=s[ix[0],ix[1]]; snow=np.clip(gaussian_filter(s,.6),0,1)*255
lift=-H*p.get('sink',0)-(p.get('top',0)*H if 'top' in p else 0); V=(V+[0,0,lift])@C.T*SC; r=np.full(len(V),-1); order=np.unique(L,return_index=True); order=order[0][np.argsort(order[1])]; r[order]=np.arange(len(order)); k=np.zeros((len(V),4),int); w=np.zeros((len(V),4)); w[:,0]=1
P=[dict(name='Body',V=V[order],F=r[F],K=K[order],k=k,w=w,uv=uv,flat=False,glow=False)]; M=mesh('Body',P); S=shapes(P,np.zeros((1,3)),.01,int(np.clip(cf.TRIS//110,6,64)))
QC,QH,QN,QM=2,4.5,2.6,2.5   # такие же шаги стоят в Skin.luau
c=img('color',Z); y=c@[.299,.587,.114]; n_=img('normal',Z//2); mk=[img(q,Z//4,'L') for q in ('glow','rough','metal')]; metal=mk[2].max()>40
raw=pack([enc(x,QM) for x in (mk if metal else mk[:2])]+[enc(n_[...,0],QN),enc(n_[...,1],QN),enc(y,QC),enc(128+(c[...,2]-y)*.564,QH),enc(128+(c[...,0]-y)*.713,QH)]+([enc(snow,6)] if snow is not None else []))
t=M.pop('data')+'|'+base64.b64encode(raw).decode(); D=f'{ROOT}/../skins/{N}'; os.makedirs(D,exist_ok=True); [os.remove(f'{D}/{f}') for f in os.listdir(D)]; LINE='-- Собрано models/src/hq/prop_skin.py, руками не менять.'
for i in range(0,len(t),190000): open(f'{D}/{i//190000+1}.luau','w').write(f'{LINE}\nreturn "{t[i:i+190000]}"\n')
open(f'{ROOT}/Props/{N}.luau','w').write('\n'.join([LINE,'return {',f'\theight = {V[:,1].max():.2f},',f'\tskin = {{ metal = {lua(bool(metal))}, middle = {float(K.mean()):.3f}, side = {Z}, snow = {lua(snow is not None)} }},','\tbones = { { "Root", 0, 0, 0, 0 } },','\tmoving = {},','\tmeshes = {','\t\t'+lua(M)+',','\t},','\tshapes = {']+['\t\t'+lua(x)+',' for x in S]+['\t},','}','']))
lo,hi=V.min(0),V.max(0); print('PROP',N,'треуг.',M['tris'],'фигур',len(S),'размер',(hi-lo).round(1),'от',lo.round(1),'до',hi.round(1),'КБ',len(t)//1000)
