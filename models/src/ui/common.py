# Общие значки для экрана охоты: trials/wolf/IconArt.luau, один лист 3 на 3 клетки. Картинки 512 на 512 уже без фона.
# Запуск: blender -b --factory-startup -P common.py -- <папка с картинками> <куда писать IconArt.luau> [куда положить лист для просмотра]
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy,numpy as np
from moves import ARG,CELL,ROW,INSIDE,small,pack
LIST=[('jump','Jump'),('net','NetThrow'),('swap','SwitchPet'),('flag','Surrender'),('lock','Locked'),('tracks','WildTracks')]
HOLE={'Jump':(312,402,190,305)}                                                  # рваное пятно под лапой: верх, низ, лево, право
sheet=np.zeros((CELL*ROW,CELL*ROW,4))
for n,(_,name) in enumerate(LIST):
    i=bpy.data.images.load(f'{ARG[0]}/{name}.png'); w,h=i.size; a=np.empty(w*h*4,np.float32); i.pixels.foreach_get(a); a=a.reshape(h,w,4)[::-1].astype(float)
    if name in HOLE: y0,y1,x0,x1=HOLE[name]; a[y0:y1,x0:x1]=0
    ys,xs=np.where(a[...,3]>.15); a=a[ys.min():ys.max()+1,xs.min():xs.max()+1]; h,w=a.shape[:2]; k=INSIDE/max(h,w); H,W=max(1,round(h*k)),max(1,round(w*k))
    pre=np.dstack([a[...,:3]*255*a[...,3:],a[...,3]]); s=small(pre,H,W)
    y,x=n//ROW*CELL+(CELL-H)//2,n%ROW*CELL+(CELL-W)//2; sheet[y:y+H,x:x+W]=s
s=pack(sheet); print('ЗНАЧКИ',len(s)//1000,'КБ')
open(ARG[1],'w',encoding='utf-8',newline='\n').write('\n'.join(['-- Общие значки, сжатые. Собирает models/src/ui/common.py, распаковывает trials/wolf/Gem.luau.','return {','\tnames = { '+', '.join(f'"{n}"' for n,_ in LIST)+' }, -- по клеткам, слева направо',f'\tcell = {CELL},',f'\tside = {CELL*ROW},',f'\tsheet = "{s}",','}'])+'\n')
if len(ARG)>2:
    a=sheet[:CELL*2]; h,w=a.shape[:2]; a=(a[...,:3]+np.array([60,150,90])*(1-a[...,3:]))/255; i=bpy.data.images.new('o',w,h); f=np.ones((h,w,4),np.float32); f[...,:3]=a[::-1]; i.pixels.foreach_set(f.ravel()); i.filepath_raw=ARG[2]; i.file_format='PNG'; i.save()
