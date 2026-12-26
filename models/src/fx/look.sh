# look.sh имя Локация кадры [ширина] : быстрый лист кадров сцены (рендер мелко, 3 процесса)
cd /tmp/claude-0/s/360014489529/scratchpad/fx; W=${4:-480}; rm -rf plates/$1 out/$1; bash scene.sh $1 $2 $W $((W*9/16)) ${SPP:-4} $3 3
LIVE=1 SIZE=${W}x$((W*9/16)) node shoot.js live out/$1 plates/$1 film_$1.json; python3 - $1 <<'P'
import glob,sys,json; from PIL import Image,ImageDraw
n=sys.argv[1]; F=sorted(glob.glob(f'out/{n}/*.jpg')); D=json.load(open(f'film_{n}.json'))['frames']; w,h=Image.open(F[0]).size; c=4 if w<600 else 2; r=-(-len(F)//c); S=Image.new('RGB',(w*c,h*r))
for i,f in enumerate(F): im=Image.open(f); k=int(f[-7:-4]); ImageDraw.Draw(im).text((8,6),f'{k}: {D[k]["t"]-.35:.2f}',fill=(120,255,120),font_size=20); S.paste(im,(i%c*w,i//c*h))
S.save(f'look_{n}.jpg',quality=86); print(S.size,len(D))
P
