# show.py имя папка Движение=шаг[:с-по] ... : быстрая съёмка с текстурами, светом и тенью (без Cycles). Кадры папка/Движение/NNN.jpg
import sys,os,importlib; from math import *; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import bpy,numpy as np,numba as nb; from PIL import Image
from numpy import sin as nsin
N,out,*spec=sys.argv[1:]; AZ=float(os.environ.get('AZ',52)); W0,H0=int(os.environ.get('SZ',720)),int(os.environ.get('SZ',720))*3//4; SS=2; W,H=W0*SS,H0*SS
bpy.ops.wm.open_mainfile(filepath=N+'_rigged.blend'); rig=bpy.data.objects[N+'Rig']; sc=bpy.context.scene; names=[b.name for b in rig.data.bones]; rest=[np.array(b.matrix_local.inverted()) for b in rig.data.bones]; V,F,U,Wt,G=[],[],[],[],[]; k=0; col=None
for o in bpy.data.objects:
    if o.type!='MESH': continue
    me=o.data; me.calc_loop_triangles(); w=np.zeros((len(me.vertices),len(names)),'f4'); gi=[names.index(g.name) for g in o.vertex_groups]
    for v in me.vertices:
        for x in v.groups: w[v.index,gi[x.group]]=x.weight
    uv=np.array([u.uv for u in me.uv_layers.active.data],'f4'); lo=np.array([t.loops[:] for t in me.loop_triangles]); F.append(np.array([t.vertices[:] for t in me.loop_triangles])+k); U.append(uv[lo]); V.append(np.array([v.co for v in me.vertices])); Wt.append(w); k+=len(V[-1])
V,F,U,Wt=np.concatenate(V),np.concatenate(F),np.concatenate(U),np.concatenate(Wt)
T=os.environ.get('TEX',N); rd=lambda n: np.asarray(Image.open(f'tex/{T}_{n}.png').convert('RGB'),'f4')[::-1]/255
TC,TG,TA=rd('color'),rd('glow'),rd('ao')
@nb.njit(cache=True,fastmath=True)
def draw(im,zb,q,F,U,Nn,TC,TG,TA,sun,vd):
    H,W=zb.shape; th,tw=TC.shape[:2]
    for i in range(len(F)):
        a,b,c=q[F[i,0]],q[F[i,1]],q[F[i,2]]; d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if abs(d)<1e-6: continue
        x0=max(0,int(min(a[0],b[0],c[0]))); x1=min(W-1,int(max(a[0],b[0],c[0]))+1); y0=max(0,int(min(a[1],b[1],c[1]))); y1=min(H-1,int(max(a[1],b[1],c[1]))+1)
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):
                u=((x-a[0])*(c[1]-a[1])-(y-a[1])*(c[0]-a[0]))/d; v=((b[0]-a[0])*(y-a[1])-(b[1]-a[1])*(x-a[0]))/d; w=1-u-v
                if u<0 or v<0 or w<0: continue
                z=a[2]*w+b[2]*u+c[2]*v
                if z>=zb[y,x]: continue
                zb[y,x]=z; s=min(tw-1,max(0,int((U[i,0,0]*w+U[i,1,0]*u+U[i,2,0]*v)*tw))); t=min(th-1,max(0,int((U[i,0,1]*w+U[i,1,1]*u+U[i,2,1]*v)*th)))
                n0=Nn[F[i,0],0]*w+Nn[F[i,1],0]*u+Nn[F[i,2],0]*v; n1=Nn[F[i,0],1]*w+Nn[F[i,1],1]*u+Nn[F[i,2],1]*v; n2=Nn[F[i,0],2]*w+Nn[F[i,1],2]*u+Nn[F[i,2],2]*v; l=(n0*n0+n1*n1+n2*n2)**.5+1e-9; n0/=l;n1/=l;n2/=l
                f=n0*vd[0]+n1*vd[1]+n2*vd[2]
                if f<0: n0-=2*f*vd[0];n1-=2*f*vd[1];n2-=2*f*vd[2];f=-f
                g=max(0.,n0*sun[0]+n1*sun[1]+n2*sun[2]); ao=TA[t,s,0]; rim=(1-f)**3*.35
                for k in range(3): im[y,x,k]=min(1.,TC[t,s,k]**2.2*((.42+.2*n2+rim)*(.95+.05*k)*ao+1.25*g*(1.04-.05*k)*(.4+.6*ao))+(TC[t,s,k]**2.2*1.5+.03)*TG[t,s,0]*1.3)**(1/2.2)
@nb.njit(cache=True)
def mask(m,q,F):
    H,W=m.shape
    for i in range(len(F)):
        a,b,c=q[F[i,0]],q[F[i,1]],q[F[i,2]]; d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if abs(d)<1e-6: continue
        for y in range(max(0,int(min(a[1],b[1],c[1]))),min(H-1,int(max(a[1],b[1],c[1]))+1)+1):
            for x in range(max(0,int(min(a[0],b[0],c[0]))),min(W-1,int(max(a[0],b[0],c[0]))+1)+1):
                u=((x-a[0])*(c[1]-a[1])-(y-a[1])*(c[0]-a[0]))/d; v=((b[0]-a[0])*(y-a[1])-(b[1]-a[1])*(x-a[0]))/d
                if u>=0 and v>=0 and u+v<=1: m[y,x]=1
az,el=radians(AZ),radians(9); vd=np.array([sin(az)*cos(el),-cos(az)*cos(el),sin(el)]); r=np.array([cos(az),sin(az),0]); up=np.cross(vd,r); up=up if up[2]>0 else -up; tgt=np.array([0,.1,float(os.environ.get('CZ',2.9))]); DIST=26.; FO=W*float(os.environ.get('ZOOM',2.05)); cam=tgt+vd*DIST
def proj(p): d=p-cam; z=-(d@vd); return np.c_[W/2+(d@r)/z*FO,H/2-(d@up)/z*FO,z]
sun=np.array([.42*r[0]+.45*vd[0],.42*r[1]+.45*vd[1],.85]); sun/=np.linalg.norm(sun)
if os.environ.get('FIT'):      # объектив и высота взгляда по всем кадрам ролика: существо не выходит из кадра
    lo,hi=np.full(2,1e9),np.full(2,-1e9); v0,w0=np.c_[V[::7],np.ones(len(V[::7]))],Wt[::7]
    for s_ in spec:
        A=bpy.data.actions[s_.split('=')[0]]; rig.animation_data.action=A; rig.animation_data.action_slot=A.slots[0]
        for f in range(0,int(A.frame_range[1])+1,3): sc.frame_set(f); M=np.stack([np.array(rig.pose.bones[n].matrix)@q for n,q in zip(names,rest)]); d=np.einsum('vb,bij,vj->vi',w0,M,v0,optimize=True)[:,:3]-cam; z=-(d@vd); q=np.c_[(d@r)/z,(d@up)/z]; lo=np.minimum(lo,q.min(0)); hi=np.maximum(hi,q.max(0))
    tgt=tgt+up*DIST*(lo[1]+hi[1])/2; cam=tgt+vd*DIST; FO=min(.47*W/max(abs(lo[0]),abs(hi[0])),.94*H/(hi[1]-lo[1])); print('FIT',round(FO/W,2))
yy,xx=np.mgrid[0:H,0:W]; ray=((xx-W/2)/FO)[...,None]*r-((yy-H/2)/FO)[...,None]*up-vd; tt=np.where(ray[...,2]<-1e-4,-cam[2]/np.minimum(ray[...,2],-1e-4),1e9); gp=cam+ray*np.minimum(tt,1e4)[...,None]; sky=ray[...,2]>=-1e-4; fog=np.clip((tt-30)/70,0,1)[...,None]
from scipy.ndimage import gaussian_filter
a=importlib.import_module('anim_'+N) if not os.environ.get('SPEEDS') else None; SP=eval(os.environ['SPEEDS']) if a is None else a.SPEED
for s_ in spec:
    act,st_=s_.split('='); A=bpy.data.actions[act]; rig.animation_data.action=A; rig.animation_data.action_slot=A.slots[0]; end=int(A.frame_range[1]); os.makedirs(f'{out}/{act}',exist_ok=True); st_,*rng=st_.split(':'); a0,a1=[int(x) for x in rng[0].split('-')] if rng else (0,end-(act in('Walk','Run','Idle')))
    for f in range(a0,a1+1,int(st_)):
        sc.frame_set(f); M=np.stack([np.array(rig.pose.bones[n].matrix)@q for n,q in zip(names,rest)]); Tm=np.einsum('vb,bij->vij',Wt,M); v=np.einsum('vij,vj->vi',Tm[:,:3,:3],V)+Tm[:,:3,3]; n=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]); Nn=np.zeros_like(v); [np.add.at(Nn,F[:,i],n) for i in range(3)]
        off=SP.get(act,0)*f/30; ck=((np.floor(gp[...,0]/1.6)+np.floor((gp[...,1]-off)/1.6))%2)[...,None]; im=(np.where(ck>0,.235,.20)+np.array([0,.004,.02]))*(1-fog)+np.array([.50,.57,.70])*fog; im[sky]=(.50,.57,.70); sh=np.zeros((H,W),'f4'); g=v-sun*(np.maximum(v[:,2],0)/sun[2])[:,None]; g[:,2]=0; mask(sh,proj(g),F); im=(im*(1-.55*gaussian_filter(sh,5)[...,None])).astype('f4'); zb=np.full((H,W),1e9,'f4'); draw(im,zb,proj(v).astype('f4'),F,U,Nn.astype('f4'),TC,TG,TA,sun.astype('f4'),vd.astype('f4'))
        if os.environ.get('CUT'):      # вырезанное существо на прозрачном фоне
            al=(zb<1e8).astype('f4').reshape(H0,SS,W0,SS).mean((1,3)); o=(im*(zb<1e8)[...,None]).reshape(H0,SS,W0,SS,3).mean((1,3))/np.maximum(al,1e-3)[...,None]; o=np.dstack([np.clip(o,0,1),al]); ys,xs=np.nonzero(al>.02); Image.fromarray((o*255).astype('u1')).crop((xs.min(),ys.min(),xs.max()+1,ys.max()+1)).save(f'{out}/{act}/{f:03d}.png'); continue
        o=im.reshape(H0,SS,W0,SS,3).mean((1,3)); Image.fromarray((np.clip(o,0,1)*255).astype('u1')).save(f'{out}/{act}/{f:03d}.jpg',quality=95)
print('готово',N)
