# blender -b --factory-startup -P src/fx/fireart.py -- куда_папка картинка:файл.npz:вид ... [-- снимок.png] : кадры огня из fire_sim.py -> src/skins/FxFire (сетка 4 на 4, сторона 1024), вода из water_sim.py -> src/skins/FxWater.
# Три канала: насколько видно, жар, свет на дыме. Цвет по ним красит Skin.fire в игре. Нужны numpy и zstandard: они есть в самом Blender.
import sys,os,base64,numpy as np,zstandard
args=sys.argv[sys.argv.index('--')+1:]; shot=args[args.index('--')+1] if '--' in args else None; OUT,*L=args[:args.index('--')] if shot else args
Q=(2.5,2.2,4); SIDE=1024
ZZ=[(d-t,t) if d%2 else (t,d-t) for d in range(15) for t in range(max(0,d-7),min(7,d)+1)]; ZZ=[r*8+c for r,c in ZZ]
DCT=np.array([[(np.sqrt(1/8) if f==0 else .5)*np.cos((2*p+1)*f*np.pi/16) for p in range(8)] for f in range(8)]); STEP=np.array([[1+.28*(u+v)+.045*(u*u+v*v) for u in range(8)] for v in range(8)]); STEP[0,0]=.5
def enc(x,q):   # то же сжатие, что в hq/codec.py
    h,w=x.shape; b=(x-128).reshape(h//8,8,w//8,8).transpose(0,2,1,3).reshape(-1,8,8); k=DCT@b@DCT.T/8/(STEP*q); k=np.sign(k)*np.floor(np.abs(k)+np.where(np.arange(64).reshape(8,8)>0,.356,.5)); k=np.clip(k,-127,127).reshape(-1,64)[:,ZZ]; n=np.where(k.any(1),64-np.argmax(k[:,::-1]!=0,1),0)
    return n.astype('u1').tobytes()+b''.join(k[:,i].astype('i1').tobytes() for i in range(n.max()))
def grow(f,n):   # увеличить плавно
    m=f.shape[0]; x=np.clip((np.arange(n)+.5)*m/n-.5,0,m-1.001); i=x.astype(int); t=x-i; f=f[i]*(1-t)[:,None]+f[i+1]*t[:,None]; return f[:,i]*(1-t)+f[:,i+1]*t
def soft(f,times):
    for _ in range(times): p=np.pad(f,1,mode='edge'); f=(p[:-2,1:-1]+p[2:,1:-1]+p[1:-1,:-2]+p[1:-1,2:])/4
    return f
parts=[]; sheets=[]
for item in L:
    name,path=item.split(':',1); path,view=path.rsplit(':',1); F=np.load(path)['f']; n=SIDE//4
    if F.ndim==3: W=F*255; text=base64.b64encode(zstandard.ZstdCompressor(level=22).compress(b''.join(enc(W[c],Q[c]) for c in range(3)))).decode(); parts.append(text); sheets.append(W); print('WHOLE',name,len(text)//1000,'КБ'); continue   # не кадры, а один лист
    F=F[:,3*int(view):3*int(view)+3]; W=np.zeros((3,SIDE,SIDE)); edge=np.minimum.reduce(np.meshgrid(*[np.minimum(np.arange(n),n-1-np.arange(n))]*2)); rim=np.clip((edge-2)/9,0,1)
    for k,(a,h,s) in enumerate(F[:16]):
        m=np.maximum(a,1e-3); wide=soft(a,24)+1e-4; hh,ss=(np.where(a>.02,c/m,soft(c,24)/wide) for c in (h,s))   # под прозрачным продолжаем цвет края, чтобы не было каймы
        a=np.clip((a-.02)/.96,0,1)*(1 if k<11 else 1-(k-10)/6.5); r,c=k//4*n,k%4*n; A=grow(a,n)*rim
        for ch,v in enumerate((A,grow(np.clip(hh/1.15,0,1),n),grow(np.clip(ss,0,1),n))): W[ch,r:r+n,c:c+n]=v*255
    raw=b''.join(enc(W[c],Q[c]) for c in range(3)); text=base64.b64encode(zstandard.ZstdCompressor(level=22).compress(raw)).decode(); parts.append(text); sheets.append(W); print('FIRE',name,len(text)//1000,'КБ')
text='|'.join(parts); os.makedirs(OUT,exist_ok=True); [os.remove(f'{OUT}/{f}') for f in os.listdir(OUT)]
for i in range(0,len(text),190000): open(f'{OUT}/{i//190000+1}.luau','w',encoding='utf-8',newline='\n').write(f'-- Собрано models/src/fx/fireart.py, руками не менять.\nreturn "{text[i:i+190000]}"\n')
if shot:
    import bpy
    RAMP=np.array([[0,0,0,0],[.12,.30,.02,0],[.3,.80,.13,.01],[.5,1,.38,.05],[.72,1,.72,.22],[1,1,.96,.78]])
    px=[]
    for a,h,s in sheets: a=a/255; c=np.clip(np.stack([np.interp(h/255*1.15,RAMP[:,0],RAMP[:,k]) for k in (1,2,3)],-1)+np.array([.30,.26,.25])*(s/255)[...,None],0,1); px.append(c*a[...,None]+np.array([.42,.5,.45])*(1-a[...,None]))
    W=np.concatenate(px,1); im=bpy.data.images.new('o',W.shape[1],W.shape[0]); q=np.ones((*W.shape[:2],4),'f4'); q[...,:3]=W[::-1]; im.pixels.foreach_set(q.ravel()); im.filepath_raw=shot; im.file_format='PNG'; im.save()
