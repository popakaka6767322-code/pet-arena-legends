# sheet.py выход колонок сторона файлы...: сводный лист с подписями
import sys,os; from PIL import Image,ImageDraw
o,c,z,*L=sys.argv[1:]; c,z=int(c),int(z); S=Image.new('RGB',(c*z,-(-len(L)//c)*z),(20,20,20)); d=ImageDraw.Draw(S)
for i,f in enumerate(L):
    x=Image.open(f).convert('RGB'); x.thumbnail((z,z)); S.paste(x,(i%c*z+(z-x.width)//2,i//c*z+(z-x.height)//2)); d.text((i%c*z+6,i//c*z+4),os.path.basename(f)[:-4].replace('pi_',''),fill=(255,60,60))
S.save(o,quality=88)
