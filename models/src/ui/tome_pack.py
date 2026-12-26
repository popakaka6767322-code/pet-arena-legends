# tome_pack.py папка_кадров папка_значков корень_src: книга-лавка для игры. Картинки 1024x1024 в skins/Tome, где что лежит, в client/TomeArt.luau
import sys,os,glob; import numpy as np; from PIL import Image
B,A,SRC=[x+'/' for x in sys.argv[1:4]]; sys.argv[1:]=[A[:-1],os.devnull]
U,SIDE,WIDE=694/1280,1024,1.45; op=lambda f:Image.open(f).convert('RGBA')
def pack_all(items,sheets,first,top=1.):          # items: [имя, картинка, место на развороте или None]; ищет самый крупный масштаб, при котором всё влезает полками
    def lay(k):
        L=sorted(((n,max(1,round(i.width*k)),max(1,round(i.height*k))) for n,i,_ in items),key=lambda q:-q[2]); x=y=2; row=0; s=0; out={}
        for n,w,h in L:
            if w+4>SIDE: return
            if x+w+2>SIDE: x,y,row=2,y+row+4,0
            if y+h+2>SIDE: s,x,y,row=s+1,2,2,0
            if s>=sheets or h+4>SIDE: return
            out[n]=(s,x,y,w,h); x+=w+4; row=max(row,h)
        return out
    lo,hi=.05,top
    if lay(hi): lo=hi
    for _ in range(18):
        m=(lo+hi)/2
        if lay(m): lo=m
        else: hi=m
    L=lay(lo); im=[Image.new('RGBA',(SIDE,SIDE)) for _ in range(sheets)]; print('масштаб %.2f'%lo)
    for n,i,at in items: s,x,y,w,h=L[n]; im[s].paste(i.resize((w,h),Image.LANCZOS),(x,y)); cells[n]=[first+s,x,y,w,h]+([round(v*U,2) for v in at] if at else [])
    return im
cells={}; sheets=[]
# разворот двумя половинами, левая заходит под правую, чтобы не было щели
sp,on=op(B+'spread.png'),op(B+'on.png'); k=sp.width/1280
for n,x0,x1 in(('left',18,580),('right',571,1262)):
    sheets.append(sp.crop([round(v*k) for v in(x0,8,x1,672)]).resize((SIDE,SIDE),Image.LANCZOS)); cells[n]=[len(sheets),0,0,SIDE,SIDE]+[round(v*U,2) for v in(x0,8,x1-x0,664)]
film=[]
for f in sorted(glob.glob(B+'[ft][0-9]*.png')):
    i=np.array(op(f)); i[...,3]=(i[...,3].astype(float)-12).clip(0)*255/243; i=Image.fromarray(i); a=np.asarray(i)[...,3]>0      # слабая тень вокруг листа только занимала место
    ys,xs=np.nonzero(a.any(1))[0],np.nonzero(a.any(0))[0]; b=(xs[0],ys[0],xs[-1]+1,ys[-1]+1); q=1280*WIDE/i.width
    film.append((os.path.basename(f)[:-4],i.crop(b),(b[0]*q-1280*(WIDE-1)/2,b[1]*q-680*(WIDE-1)/2,(b[2]-b[0])*q,(b[3]-b[1])*q)))
sheets+=pack_all(film,3,len(sheets)+1)
T=[1.62,.02,-1.58,-3.18]; X=lambda x:571.3+x*79.84; Y=lambda y:340-y*79.84; bits=[]     # выбранные закладки: куски того же разворота
for i,y in enumerate(T):
    b=(1079,Y(y+.86),1262,Y(y-.86)); bits.append(('on%d'%(i+1),on.crop([round(v*k) for v in b]).resize((280,210),Image.LANCZOS),(b[0],b[1],b[2]-b[0],b[3]-b[1])))
s=op(B+'seal.png'); s=s.crop(s.getbbox())
for n,i,z in[('ring',0,430),('bigSilver',0,250),('bigGold',0,250),('seal',s,150),('glow',0,200),('ray',0,200),('dust',0,170),('blot',0,170)]+[('rune%d'%i,0,72) for i in range(1,7)]:
    i=i or op(A+n+'.png'); r=z/max(i.size); bits.append((n,i.resize((round(i.width*r),round(i.height*r)),Image.LANCZOS),None))
sheets+=pack_all(bits,1,len(sheets)+1)
import pack as P                                    # тот же сжиматель, что у рамок интерфейса
t=[]
for n,i in enumerate(sheets): i.save(A+'px_tome%d.png'%(n+1)); t.append(P.pack(i,edge=16)); print('лист',n+1,len(t[-1])//1024,'КБ')
t='|'.join(t); D=SRC+'skins/Tome'; os.makedirs(D,exist_ok=True); [os.remove(f) for f in glob.glob(D+'/*.luau')]; LINE='-- Собрано models/src/ui/tome_pack.py, руками не менять.'
for i in range(0,len(t),190000): open(f'{D}/{i//190000+1}.luau','w').write(f'{LINE}\nreturn "{t[i:i+190000]}"\n')
lua=lambda c:'{ '+', '.join(f'{v:g}' for v in c)+' }'; flip=lambda p:[f'\t\t{lua(cells[n])},' for n in sorted(cells) if n[0]==p and n[1:].isdigit()]
open(SRC+'client/TomeArt.luau','w').write('\n'.join([LINE,'-- { лист, место на листе x y w h, место на развороте x y w h }','return {','\tfly = { -- сначала полёт, потом раскрытие']+flip('f')+['\t},','\tturn = {']+flip('t')+['\t},']+[f'\t{n} = {lua(c)},' for n,c in cells.items() if not n[1:].isdigit()]+['}',''])); print('всего',len(t)//1024,'КБ')
