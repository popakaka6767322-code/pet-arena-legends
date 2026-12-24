# pvs.py выход имя...: листы предпросмотра по 10 моделей
import sys; from PIL import Image,ImageDraw; o,*L=sys.argv[1:]; S=Image.new('RGB',(2000,(len(L)+1)//2*250)); d=ImageDraw.Draw(S)
for i,n in enumerate(L): S.paste(Image.open(f'view/p_{n}.png').resize((1000,250)),((i%2)*1000,i//2*250)); d.text(((i%2)*1000+4,i//2*250+232),n,fill=(200,0,0))
S.save(o,quality=88)
