# Значки ударов для кнопок охоты: trials/wolf/MoveArt.luau, у каждого питомца свой лист 3 на 3 клетки.
# Берёт картинки 512 на 512 на цветном фоне (Вид-LMB, RMB, Q, E, R, Shift), снимает фон и сжимает как pack.py.
# Запуск: blender -b --factory-startup -P moves.py -- <папка с картинками> <куда писать MoveArt.luau> [куда положить лист для просмотра]
import sys,base64,bpy,numpy as np,zstandard
ARG=sys.argv[sys.argv.index('--')+1:]; D,OUT=ARG[0]+'/',ARG[1]
PETS={                                                                           # низ, середина и верх фона, обводка рисунка
    'AshWolf':(0xC3322B,0xF57B28,0xFFE0A0,0x7C2C25),'RiverDrake':(0x007E86,0x12D0C5,0xB6FFF0,0x005B68),'StoneGolem':(0xB0771C,0xEFB33C,0xD0F9A2,0x704810),
    'ShadowPanther':(0x6925A5,0xAE55F1,0xE1B9FF,0x4A176F),'Sabertooth':(0x086BAF,0x1CBEF0,0xAFEFFF,0x11487A),'StormGriffin':(0x5375B7,0x83BAF6,0xE4F6FF,0x344E83),
    'Cerberus':(0xA82153,0xE64A73,0xFFB7CF,0x671733),'FrostBear':(0x3162BE,0x60C8FF,0xCFF7FF,0x233C86),'RuneRhino':(0xA64024,0xF37B35,0xFFD19A,0x692A16)}
KEYS=['LMB','RMB','Q','E','R','Shift']; NAMES=['bite','heavy','first','second','best','dash']
CELL,ROW,INSIDE,HALF=128,3,120,256
FLAT={('RiverDrake','E'):.66}                                                    # водоворот лежит на земле: сверху он похож на вертушку
def load(p):
    i=bpy.data.images.load(p); w,h=i.size; a=np.empty(w*h*4,np.float32); i.pixels.foreach_get(a); bpy.data.images.remove(i); a=a.reshape(h,w,4)[::-1,:,:3].astype(float)*255
    return a.reshape(HALF,2,HALF,2,3).mean((1,3))
def spread(m,n):                                                                 # расширить пятно на n точек
    for _ in range(n): k=m.copy(); k[1:]|=m[:-1]; k[:-1]|=m[1:]; k[:,1:]|=m[:,:-1]; k[:,:-1]|=m[:,1:]; m=k
    return m
def fill(a,known,turns=900):                                                     # дорисовать неизвестное плавно от соседей, от крупного к мелкому
    if a.shape[0]>8:
        h,w=a.shape[0]//2,a.shape[1]//2; k=known.reshape(h,2,w,2).sum((1,3)); s=(a*known[...,None]).reshape(h,2,w,2,-1).sum((1,3))/np.maximum(k,1)[...,None]
        low=fill(s,k>0); a=np.where(known[...,None],a,low.repeat(2,0).repeat(2,1))
    else: a=np.where(known[...,None],a,a[known].mean(0) if known.any() else 0)
    for _ in range(12):
        p=np.pad(a,((1,1),(1,1),(0,0)),'edge'); a=np.where(known[...,None],a,(p[:-2,1:-1]+p[2:,1:-1]+p[1:-1,:-2]+p[1:-1,2:])/4)
    return a
def tone(v): return np.array([v>>16&255,v>>8&255,v&255],float)
def slope(pet):                                                                  # фон без блика: верх, на 45 % середина, потом низ
    low,mid,top=(tone(v) for v in PETS[pet][:3]); t=(np.arange(HALF)+.5)/HALF; row=np.where(t[:,None]<.45,top+(mid-top)*(t/.45)[:,None],mid+(low-mid)*((t-.45)/.55)[:,None]); return np.repeat(row[:,None],HALF,1)
def shine(all_):                                                                 # белый блик на фоне у всех один: берём его там, где он открыт хотя бы у одного
    votes=[]
    for pet,six in all_.items():
        g=slope(pet); room=255-g; k=room.argmax(2)[...,None]; gap=np.take_along_axis(room,k,2)[...,0]
        for im in six:
            a=np.take_along_axis(im-g,k,2)[...,0]/gap; fit=np.abs(im-(g+a[...,None]*room)).max(2)<2.5; votes.append(np.where(fit&(a>-.02)&(a<.6)&(gap>40),a,np.nan))
    v=np.sort(np.stack(votes),0); n=(~np.isnan(v)).sum(0); best=np.full(n.shape,np.nan); tight=np.full(n.shape,9.)
    for i in range(len(v)-3):                                                    # самая тесная четвёрка ответов
        d=v[i+3]-v[i]; d=np.where(np.isnan(d),9,d); w=d<tight; tight[w]=d[w]; best[w]=v[i+1][w]
    ok=tight<.02; print('блик найден на',round(ok.mean()*100),'%'); return fill(np.where(ok,best,0)[...,None],ok)
def cut(im,back,line):                                                           # цвет и прозрачность рисунка
    off=np.abs(im-back).max(2); empty=off<5
    out=np.zeros_like(empty); out[0]=out[-1]=True; out[:,0]=out[:,-1]=True; out&=empty
    while True:
        k=spread(out,1)&empty
        if (k==out).all(): break
        out=k
    holes=empty&~out; calm=~spread(~(off<3),2); out|=spread(calm,3)&holes        # просветы внутри рисунка
    far=np.zeros(out.shape); m=out.copy()
    for n in range(1,9): k=spread(m,1); far[k&~m]=n; m=k
    far[~m]=9
    o=tone(line); soft=np.clip(np.linalg.norm(im-back,axis=2)/np.linalg.norm(o-back,axis=2),0,1); a=np.where(out,0,np.maximum(soft,np.clip((far-2)/4,0,1)))
    rgb=np.clip((im-(1-a[...,None])*back)/np.maximum(a,.12)[...,None],0,255); return rgb,a
def size(a,n):                                                                   # честное уменьшение по площади
    h=a.shape[0]; e=np.arange(n+1)*h/n; W=np.array([[max(0,min(e[i+1],k+1)-max(e[i],k)) for k in range(h)] for i in range(n)]); W/=W.sum(1,keepdims=True); return W
def small(pre,H,W): return np.einsum('ikc,lk->ilc',np.einsum('ij,jkc->ikc',size(pre,H),pre),size(pre.transpose(1,0,2),W))
def icon(im,back,line,flat):
    rgb,a=cut(im,back,line); ys,xs=np.where(a>.15); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1; h,w=y1-y0,x1-x0
    pre=np.dstack([rgb*a[...,None],a])[y0:y1,x0:x1]; k=INSIDE/max(h*flat,w); H,W=max(1,round(h*flat*k)),max(1,round(w*k))
    s=small(pre,H,W); cell=np.zeros((CELL,CELL,4)); y,x=(CELL-H)//2,(CELL-W)//2; cell[y:y+H,x:x+W]=s; return cell
C=np.array([[np.sqrt((1 if u==0 else 2)/8)*np.cos((2*x+1)*u*np.pi/16) for x in range(8)] for u in range(8)])
ZZ=[]
for d in range(15):
    for t in range(max(0,d-7),min(7,d)+1): r,c=(d-t,t) if d%2 else (t,d-t); ZZ.append(r*8+c)
def enc(x,q,dz=.36):                                                             # то же, что hq/codec.py, но без scipy
    h,w=x.shape; b=(x-128).reshape(h//8,8,w//8,8).transpose(0,2,1,3).reshape(-1,8,8); c=C@b@C.T/8; y=np.array([[1+.28*(u+v)+.045*(u*u+v*v) for u in range(8)] for v in range(8)]); y[0,0]=.5
    k=c/(y*q); k=np.sign(k)*np.floor(np.abs(k)+np.where(np.arange(64).reshape(8,8)>0,1-.5-dz*.4,.5)); k=np.clip(k,-127,127).reshape(-1,64)[:,ZZ]; n=np.where(k.any(1),64-np.argmax(k[:,::-1]!=0,1),0); return n.astype('u1'),k.astype('i1')
def pack(s):
    a=s[...,3]; rgb=fill(s[...,:3]/np.maximum(a,1e-6)[...,None],a>.5) if (a>.5).any() else s[...,:3]; rgb=np.where(a[...,None]>.5,s[...,:3]/np.maximum(a,1e-6)[...,None],rgb).clip(0,255)
    Y=rgb@[.299,.587,.114]; ch=[Y,(rgb[...,2]-Y)/1.772+128,(rgb[...,0]-Y)/1.402+128]; al=(a*255).round().clip(0,255).astype('u1'); al[al<6]=0
    return base64.b64encode(zstandard.ZstdCompressor(level=22).compress(al.tobytes()+b''.join(n.tobytes()+b''.join(k[:,i].tobytes() for i in range(64) if i<n.max()) for n,k in (enc(c,q) for c,q in zip(ch,(2,4.5,4.5)))))).decode()
if __name__=='__main__':
    L=['-- Значки ударов, сжатые. Собирает models/src/ui/moves.py, распаковывает trials/wolf/Gem.luau.','return {','\tnames = { '+', '.join('"%s"'%n for n in NAMES)+' }, -- по клеткам, слева направо',f'\tcell = {CELL},',f'\tside = {CELL*ROW},']; show=[]
    ALL={pet:[load(f'{D}{pet}-{k}.png') for k in KEYS] for pet in PETS}; WHITE=shine(ALL)
    for pet,six in ALL.items():
        line=PETS[pet][3]; back=slope(pet); back+=WHITE*(255-back); sheet=np.zeros((CELL*ROW,CELL*ROW,4))
        for i,im in enumerate(six): y,x=i//ROW*CELL,i%ROW*CELL; sheet[y:y+CELL,x:x+CELL]=icon(im,back,line,FLAT.get((pet,KEYS[i]),1))
        s=pack(sheet); L.append(f'\t{pet} = "{s}",'); show.append(sheet[:CELL*2]); print('ЗНАЧКИ',pet,len(s)//1000,'КБ')
    open(OUT,'w',encoding='utf-8',newline='\n').write('\n'.join(L)+'\n}\n')
    if len(ARG)>2:
        rows=[np.hstack(show[i:i+3]) for i in range(0,9,3)]; a=np.vstack(rows); h,w=a.shape[:2]; y,x=np.mgrid[:h,:w]; g=np.where(((y//16+x//16)%2)[...,None],150.,225.); a=(a[...,:3]+g*(1-a[...,3:]))/255
        i=bpy.data.images.new('o',w,h); f=np.ones((h,w,4),np.float32); f[...,:3]=a[::-1]; i.pixels.foreach_set(f.ravel()); i.filepath_raw=ARG[2]; i.file_format='PNG'; i.save()
