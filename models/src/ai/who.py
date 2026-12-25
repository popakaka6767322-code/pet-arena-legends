# who.py имя x0,x1,z0,z1 [y0,y1]: какие кости держат поверхность в этом окне (клетки); слева цвет по кости, справа список
import sys,bpy,numpy as np; sys.path[:0]=['.']; import aikit; from PIL import Image,ImageDraw
n=sys.argv[1]; x0,x1,z0,z1=[float(q) for q in sys.argv[2].split(',')]; Y=[float(q) for q in sys.argv[3].split(',')] if len(sys.argv)>3 else [-99,99]
cf=aikit.conf(n); bpy.ops.wm.open_mainfile(filepath=f'../hq/x{n}_rigged.blend'); o=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('Body')); G=[g.name for g in o.vertex_groups]
a=np.array(cf.to((0,0,0))); s=np.array([cf.to((1,0,0))[0]-a[0],cf.to((0,1,0))[1]-a[1],cf.to((0,0,1))[2]-a[2]]); V=(np.array([o.matrix_world@v.co for v in o.data.vertices])-a)/s
k=np.array([max(v.groups,key=lambda g:g.weight).group if v.groups else 0 for v in o.data.vertices]); S=700/max(x1-x0,z1-z0); im=Image.new('RGB',(int((x1-x0)*S),int((z1-z0)*S)),'white'); d=ImageDraw.Draw(im); C={}; P=['red','blue','green','orange','purple','black','cyan','brown','magenta','gray']
F=[tuple(p.vertices) for p in o.data.polygons]; T=sorted((V[list(f),1].mean(),f) for f in F if ((V[list(f),0]>x0)&(V[list(f),0]<x1)&(V[list(f),2]>z0)&(V[list(f),2]<z1)&(V[list(f),1]>Y[0])&(V[list(f),1]<Y[1])).all())[::-1]
for _,f in T:
    b=k[f[0]]; C.setdefault(b,P[len(C)%10]); d.polygon([((V[i,0]-x0)*S,(z1-V[i,2])*S) for i in f],fill=C[b],outline='white')
im.save(f'view/w_{n}.png'); print({G[b]:c for b,c in C.items()})
