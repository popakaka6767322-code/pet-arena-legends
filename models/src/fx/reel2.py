# reel2.py шрифт : ролик лучших ударов из best.txt -> best_strikes.mp4 (1280x720)
import glob,subprocess,sys; from PIL import Image,ImageDraw,ImageFont
W=dict(v_swamp=('Болотный шаман','Зов болот','#8FE2FF'),v_golem=('Каменный голем','Землетрясение','#C0F56A'),v_saber=('Саблезуб','Охота бури','#9CF5E4'),v_mino=('Минотавр','Гнев лабиринта','#C0F56A'),v_lich=('Лич','Последний указ','#D48CFF'),v_garg=('Горгулья','Взгляд камня','#C0F56A'),v_elf=('Эльфийка-следопыт','Стрела бури','#9CF5E4'),v_phoe=('Феникс','Рассвет','#FFE07A'),v_oni=('Они-воевода','Праздник огня','#FF9A5C'))
big,small=ImageFont.truetype(sys.argv[1],30),ImageFont.truetype(sys.argv[1],20)
p=subprocess.Popen(['ffmpeg','-nostdin','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r','30','-i','pipe:0','-c:v','libx264','-crf','20','-preset','slow','-pix_fmt','yuv420p','-movflags','+faststart','best_strikes.mp4'],stdin=subprocess.PIPE)
for n in [l.split()[0] for l in open('best.txt') if l.strip()]:
    F=sorted(glob.glob(f'out/{n}/*.jpg')); who,what,col=W[n]; c=tuple(int(col[i:i+2],16) for i in (1,3,5)); print(n,len(F))
    for f in F+[None]*5:
        im=Image.open(f).convert('RGB').resize((1280,720),Image.LANCZOS) if f else Image.new('RGB',(1280,720))
        if f:
            d=ImageDraw.Draw(im); d.text((40,664),who,font=big,fill=c,stroke_width=3,stroke_fill=(0,0,0)); d.text((1240-d.textlength(what,font=small),674),what,font=small,fill=(214,208,196),stroke_width=3,stroke_fill=(0,0,0))
        p.stdin.write(im.tobytes())
p.stdin.close(); p.wait()
