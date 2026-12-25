# sheet55.py выход: общий лист всех существ по локациям, имена и стихии из Data.luau
import re,sys,glob; from PIL import Image,ImageDraw,ImageFont,ImageFilter
G='/home/user/pet-arena-legends/src/shared/Data.luau'; D=open(G).read(); F=dict(x.split(':') for x in open('map25.txt').read().split()+'elf:ElfRanger fairy:FairyGuard angel:WingedGuard djinn:Djinn harpy:Harpy goblin:GoblinRaider skelet:SkeletonGuard frost:FrostGiant moroz:Moroz golem:StoneGolem griffin:StormGriffin stag:CelestialStag panther:ShadowPanther serpent:SeaSerpent spirit:ForestSpirit boar:MossBoar treant:Treant toad:SwampShaman leshy:Leshy gargoyle:Gargoyle sphinx:Sphinx bdragon:BoneDragon minotaur:Minotaur salam:Salamander cerber:Cerberus phoenix:Phoenix demon:FlameLord unicorn:MoonUnicorn drake:SkyDragon wolf:AshWolf'.split()); B={v:k for k,v in F.items()}
S={m[1]:(m[2],m[3]) for m in re.finditer(r'\n\t(\w+) = \{\n\t\tname = "(.*?)",\n\t\tfamily = "(\w+)"',D[D.index('Data.species = {'):])}; fam={m[1]:'%02X%02X%02X'%tuple(int(int(m[3][i:i+2],16)*.72+255*.28) for i in (0,2,4)) for m in re.finditer(r'(\w+) = \{ name = "([^"]+)", beats = "\w+", color = "(\w{6})"',D)}
R=[('Первые: алтари на площади',['AshWolf','SeaSerpent','StormGriffin','StoneGolem'])]
for m in re.finditer(r'id = "(\w+)",\n\t\tname = "(.*?)",\n\t\tmin = (\d+),\n\t\tmax = (\d+),(.*?)guardian = \{ species = "(\w+)"',D,re.S):
    w=re.findall(r'"(\w+)"',re.search(r'wild = \{(.*?)\}',m[5],re.S)[1]); r=re.findall(r'"(\w+)"',re.search(r'rares = \{(.*?)\}',m[5])[1]); R.append((f'{m[2]}, уровни {m[3]}–{m[4]}',w+r+[m[6]]))
R[0][1].append('Moroz'); assert sum(len(l) for _,l in R)==len(S)==55,(sum(len(l) for _,l in R),len(S)); assert len(fam)==6
fams=re.findall(r'(\w+) = \{ name = "([^"]+)", beats',D); C,T,H,K=10,230,250,46; f=lambda s,b=1: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf' if b else '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',s); rows=[]
O=Image.new('RGB',(C*T,sum(H+K for _ in R)),(24,27,40)); d=ImageDraw.Draw(O); y=0
for t,l in R:
    d.rectangle((0,y,C*T,y+K-6),fill=(38,43,62)); d.text((16,y+6),t,font=f(22),fill=(255,226,150)); X=C*T-16
    if y==0:
        for k,n in reversed(fams): X-=d.textlength(n,font=f(18)); d.text((X,y+9),n,font=f(18),fill='#'+fam[k]); X-=24
    y+=K; x0=(C-len(l))*T//2
    for i,s in enumerate(l):
        x=x0+i*T; im=Image.open(f'cut/{B[s]}.png'); k=min((T-14)/im.width,(H-44)/im.height); im=im.resize((int(im.width*k),int(im.height*k)),3); sh=Image.new('L',(T,H)); ImageDraw.Draw(sh).ellipse((30,H-52,T-30,H-30),fill=120); O.paste((8,9,14),(x,y),sh.filter(ImageFilter.GaussianBlur(7))); O.paste(im,(x+(T-im.width)//2,y+H-38-im.height),im)
        n,fm=S[s]; w=d.textlength(n,font=f(14)); d.text((x+(T-w)/2,y+H-28),n,font=f(14),fill='#'+fam.get(fm,'FFFFFF'))
    y+=H
O.save(sys.argv[1],quality=90); print(O.size)
