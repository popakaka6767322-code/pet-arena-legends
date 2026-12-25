# sheet.py выход.jpg столбцы [ширина клетки]
import sys,glob; from PIL import Image
o,c=sys.argv[1],int(sys.argv[2]); w=int(sys.argv[3]) if len(sys.argv)>3 else 640; F=sorted(glob.glob(o+'_t/*.jpg')); I=[Image.open(f) for f in F]; h=w*I[0].height//I[0].width; O=Image.new('RGB',(c*w,-(-len(I)//c)*h))
for i,x in enumerate(I): O.paste(x.resize((w,h)),(i%c*w,i//c*h))
O.save(o,quality=90)
