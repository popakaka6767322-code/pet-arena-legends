# cut.py выход.mp4 папка=Имя ... : склейка роликов с подписями
import os,sys,shutil,glob,subprocess
from PIL import Image,ImageDraw,ImageFont
f='/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'; F,G=ImageFont.truetype(f,26),ImageFont.truetype(f,20); out=sys.argv[1]; t='cut_'+os.path.basename(out)[:-4]
shutil.rmtree(t,ignore_errors=True); os.makedirs(t); n=0
R=dict(Idle='Стойка',Walk='Ходьба',Run='Бег',Attack='Атака',Cast='Заклинание',Buff='Усиление',Ultimate='Особая способность',Hit='Получил удар',Faint='Поражение')
for a in sys.argv[2:]:
    d,name=a.split('=')
    for k,ru in R.items():
        fs=sorted(glob.glob(f'{d}/{k}/*.png'))
        if not fs: continue
        q={'Idle':[x for x in fs for _ in (0,1)][:90],'Walk':fs*(1 if len(fs)>50 else 2),'Run':fs*(1+60//len(fs)),'Hit':fs+fs[-1:]*8,'Faint':fs+fs[-1:]*20}.get(k,fs+fs[-1:]*10)
        for x in q: im=Image.open(x).convert('RGB'); e=ImageDraw.Draw(im); o=dict(fill=(255,255,255),stroke_width=2,stroke_fill=(30,30,40)); e.text((16,10),name,font=F,**o); e.text((16,42),ru,font=G,**o); im.save(f'{t}/{n:05d}.jpg',quality=92); n+=1
print(n/30,'c'); 
