# Укладывает рамки и значки интерфейса в src/client/Art.luau: прозрачность как есть, цвет сжат как у существ (hq/codec.py).
# Запуск: python pack.py <папка с картинками> <куда писать Art.luau>
import sys,os,base64
import numpy as np,zstandard
from PIL import Image,ImageDraw
from scipy import ndimage as nd
sys.path.insert(0,os.environ.get('CODEC') or os.path.join(os.path.dirname(os.path.abspath(__file__)),'../hq')); import codec
D,OUT=sys.argv[1]+'/',sys.argv[2]
ICONS=['claw','book','scroll','pouch','swords','coin','Fire','Water','Air','Earth','Light','Shadow','trap','flask','horn','skull','cross','arrow','lock','check','star','gem','up','trapSilver','trapGold']
CELL,ROW=128,5
def pack(im,q=(2,4.5,4.5),edge=128):   # edge: точки прозрачнее этого берут цвет соседней плотной; для картинок с тенью меньше, иначе тень станет цвета бумаги
    x=np.asarray(im.convert('RGBA')).astype(float); a=x[...,3]; a[a<6]=0; rgb=x[...,:3]
    ix=nd.distance_transform_edt(a<edge,return_distances=False,return_indices=True); near=rgb[ix[0],ix[1]]; soft=np.dstack([nd.gaussian_filter(near[...,k],3) for k in range(3)])
    t=np.clip(a/255*4,0,1)[...,None]; rgb=np.where(a[...,None]>=edge,rgb,near*t+soft*(1-t))         # под прозрачным продолжаем цвет края, чтобы не было каймы
    Y=rgb@[.299,.587,.114]; ch=[Y,(rgb[...,2]-Y)/1.772+128,(rgb[...,0]-Y)/1.402+128]
    raw=a.round().astype('u1').tobytes()+b''.join(n.tobytes()+b''.join(k[:,i].tobytes() for i in range(k.shape[1]) if i<n.max()) for n,k in (codec.enc(c,s) for c,s in zip(ch,q)))
    return base64.b64encode(zstandard.ZstdCompressor(level=22).compress(raw)).decode()
if __name__=='__main__':
    f=Image.open(D+'frame.png').convert('RGBA'); m=Image.new('L',(1024*4,1024*4)); ImageDraw.Draw(m).polygon([(v[0]*4,v[1]*4) for v in ((512.5,53),(556,99.5),(512.5,146.5),(470,99.5))],fill=255)
    f.putalpha(m.resize((1024,1024),Image.LANCZOS)); f.crop((464,51,562,149)).resize((128,128),Image.LANCZOS).save(D+'gem.png')
    atlas=Image.new('RGBA',(CELL*ROW,CELL*ROW))
    for i,n in enumerate(ICONS): atlas.paste(Image.open(D+n+'.png').convert('RGBA').resize((120,120),Image.LANCZOS),(i%ROW*CELL+4,i//ROW*CELL+4))
    L=['-- Рамки и значки интерфейса, сжатые. Собирает models/src/ui/pack.py, распаковывает Look.luau.','return {',
       '\tnames = { '+', '.join('"%s"'%n for n in ICONS)+' }, -- значки по клеткам, слева направо']
    L.append(f'\tcell = {CELL},')
    for n,im in [('icons',atlas)]+[(n,Image.open(D+'ui_'+n+'.png')) for n in ('window','body','trim','card','slot','edge','stone')]:
        s=pack(im); L.append(f'\t{n} = {{ side = {im.size[0]}, data = "{s}" }},'); print(n,im.size[0],len(s)//1024,'КБ')
    open(OUT,'w').write('\n'.join(L)+'\n}\n'); print('всего',os.path.getsize(OUT)//1024,'КБ')
