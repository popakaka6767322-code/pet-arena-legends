# reel.py : ролики сцен с подписью стихии: scene_<имя>.mp4 и общий all_scenes.mp4
import glob,subprocess,sys; from PIL import Image,ImageDraw,ImageFont
S=[('water','Вода','Цунами','Морской змей'),('air','Воздух','Гроза','Грозовой грифон'),('earth','Земля','Живая лавина','Рунный носорог'),('light','Свет','Благословение дракона','Цилинь'),('shadow','Тень','Затмение','Теневая пантера')]
FONT=sys.argv[1]; big,small=ImageFont.truetype(FONT,30),ImageFont.truetype(FONT,20)
COL=dict(water='#8FE2FF',air='#9CF5E4',earth='#C0F56A',light='#FFE07A',shadow='#D48CFF')
def pipe(out): return subprocess.Popen(['ffmpeg','-nostdin','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r','30','-i','pipe:0','-c:v','libx264','-crf','19','-preset','slow','-pix_fmt','yuv420p','-movflags','+faststart',out],stdin=subprocess.PIPE)
whole=pipe('all_scenes.mp4') if not sys.argv[2:] else None
for n,element,move,who in S:
    if sys.argv[2:] and n not in sys.argv[2:]: continue
    F=sorted(glob.glob(f'out/{n}/*.jpg')); order=F[10:0:-1]+F; one=pipe(f'scene_{n}.mp4'); print(n,len(F))
    for k,f in enumerate(order+[None]*6):
        im=Image.open(f).convert('RGB').resize((1280,720),Image.LANCZOS) if f else Image.new('RGB',(1280,720))
        if f:
            d=ImageDraw.Draw(im); a=1; c=tuple(int(int(COL[n][i:i+2],16)*a) for i in (1,3,5)); g=tuple(int(x*a) for x in (214,208,196))
            t=f'{element}: {move}'; d.text((40,664),t,font=big,fill=c,stroke_width=3,stroke_fill=(0,0,0)); d.text((1240-d.textlength(who,font=small),674),who,font=small,fill=g,stroke_width=3,stroke_fill=(0,0,0))
        b=im.tobytes(); one.stdin.write(b)
        if whole: whole.stdin.write(b)
    one.stdin.close(); one.wait()
if whole: whole.stdin.close(); whole.wait()
