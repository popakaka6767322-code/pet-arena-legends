# mon.py папка выход.jpg [сколько] [с какого]: лист кадров ролика
import sys,glob; from PIL import Image
n=int(sys.argv[3]) if len(sys.argv)>3 else 12; F=sorted(glob.glob(sys.argv[1]+'/*.jpg'))[int(sys.argv[4]) if len(sys.argv)>4 else 0:]; F=[F[i*len(F)//n] for i in range(n)]; O=Image.new('RGB',(1920,360*-(-n//3)))
for i,f in enumerate(F): O.paste(Image.open(f).resize((640,360)),(i%3*640,i//3*360))
O.save(sys.argv[2],quality=88)
