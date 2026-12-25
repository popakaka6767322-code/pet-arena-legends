# film25.py выход: ролик о 25 новых существах, по странице на локацию -> mp4. Кадры берёт из clip/ (clips.sh), виды островов из ../world/H_*.jpg
import subprocess,sys,re; from PIL import Image,ImageDraw,ImageFont
D=open('/home/user/pet-arena-legends/src/shared/Data.luau').read(); F=dict(x.split(':') for x in open('map25.txt').read().split()); NM={m[1]:m[2] for m in re.finditer(r'\n\t(\w+) = \{\n\t\tname = "(.*?)",\n\t\tfamily',D)}
P30=[('','Первые, гость праздника и фея','wolf serpent griffin golem moroz fairy'),('','Зелёные холмы и Старый лес','goblin spirit panther stag boar toad'),('','Старый лес и Забытые руины','elf treant leshy skelet gargoyle djinn'),('','Забытые руины и Огненные горы','sphinx bdragon minotaur salam cerber phoenix'),('','Огненные горы и Небесный предел','demon harpy frost angel unicorn drake')]
P=[('GreenHills','Зелёные холмы','owl kobold rdrake rhino saber'),('OldForest','Старый лес','were raven basil hydra fox'),('Ruins','Забытые руины','jackal lich manti abyss qilin'),('FireMountains','Огненные горы','orc oni behem night wyvern'),('SkyLimit','Небесный предел','thunder icebear dknight turtle titan')]
M=[('Walk','Ходьба',70),('Run','Бег',60),('Attack','Атака',0),('Cast','Заклинание',0),('Ultimate','Особая способность',0)]
import glob; f=lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',s); only=sys.argv[2:]
if only==['30']: P,only=P30,[]; F.update(x.split(':') for x in re.search(r"'(elf:\S.*?)'",open('sheet55.py').read())[1].split())
ff=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1920x1080','-r','30','-i','-','-c:v','libx264','-preset','medium','-crf','23','-pix_fmt','yuv420p','-movflags','+faststart',sys.argv[1]],stdin=subprocess.PIPE)
for isl,t,l in P:
    if only and isl not in only: continue
    l=l.split(); fr={(n,a):sorted(glob.glob(f'clip/{n}/{a}/*.jpg')) for n in l for a,_,_ in M}; assert all(fr.values()),[k for k,v in fr.items() if not v]
    views=isl and [Image.open(f'../world/H_{isl}{i}.jpg').resize((854,480),3).crop((107,0,747,480)) for i in range(5)]; total=0
    seg=[(a,ru,n0 or max(len(fr[n,a]) for n in l)+6) for a,ru,n0 in M]; T=sum(s[2] for s in seg)
    for a,ru,N in seg:
        for k in range(N):
            O=Image.new('RGB',(1920,1080),(24,27,40)); d=ImageDraw.Draw(O); d.text((36,34),t,font=f(44),fill=(255,226,150)); w=d.textlength(ru,font=f(38)); d.text((1884-w,38),ru,font=f(38),fill=(235,240,250))
            for i,n in enumerate(l):
                q=fr[n,a]; im=Image.open(q[k%len(q)] if a in('Walk','Run') else q[min(k,len(q)-1)]); x,y=i%3*640,120+i//3*480; O.paste(im,(x,y)); s=NM[F[n]]; d.text((x+18,y+12),s,font=f(26),fill=(255,255,255),stroke_width=3,stroke_fill=(20,24,36))
            if views: O.paste(views[min(4,total*5//T)],(1280,600)); d.text((1298,612),'На острове',font=f(26),fill=(255,255,255),stroke_width=3,stroke_fill=(20,24,36)); d.line((640,120,640,1080),fill=(24,27,40),width=4); d.line((1280,120,1280,1080),fill=(24,27,40),width=4); d.line((0,600,1920,600),fill=(24,27,40),width=4)
            ff.stdin.write(O.tobytes()); total+=1
ff.stdin.close(); print('код',ff.wait())
