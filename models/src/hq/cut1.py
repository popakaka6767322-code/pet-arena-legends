# cut1.py папка выход.mp4 "Имя": ролик одного существа. Кадры реже 30 в секунду повторяются
import sys,glob,os,subprocess; from PIL import Image,ImageDraw,ImageFont
D,out,name=sys.argv[1:4]; f='/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'; F,G=ImageFont.truetype(f,34),ImageFont.truetype(f,26); n=0; w,h=Image.open(glob.glob(D+'/Idle/*.png')[0]).size
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{w}x{h}','-r','30','-i','-','-c:v','libx264','-pix_fmt','yuv420p','-crf','18','-movflags','+faststart',out],stdin=subprocess.PIPE)
for a,t,rep in (('Idle','Стойка',1),('Run','Бег',5),('Attack','Атака',2),('Ultimate','Особая способность',2)):
    fs=sorted(glob.glob(f'{D}/{a}/*.png')); st=int(os.path.basename(fs[1])[:3])-int(os.path.basename(fs[0])[:3])
    for q in fs*rep:
        im=Image.open(q).convert('RGB'); d=ImageDraw.Draw(im); o=dict(fill=(255,255,255),stroke_width=2,stroke_fill=(30,30,40)); d.text((18,12),name,font=F,**o); d.text((18,54),t,font=G,**o); [p.stdin.write(im.tobytes()) for _ in range(st)]; n+=st
p.stdin.close(); p.wait(); print(n/30,'с')
