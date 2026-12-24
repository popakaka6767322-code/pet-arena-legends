# frames.sh имя выход азимут Движение:кадр ... : лист кадров с текстурой; кадры одного движения снимаются одним запуском
cd /tmp/claude-0/s/360014489529/scratchpad/hq; export PYTHONPATH=../pets:../hq:../ai OPENBLAS_NUM_THREADS=1; n=$1; out=$2; az=$3; shift 3; d=../ai/fr/$n; mkdir -p $d; spec=(); for q in "$@"; do a=${q%%:*}; f=${q##*:}; spec+=("$a=1:$f-$f"); done
AZ=$az SZ=${SZ:-560} TEX=x${n}2 ../bl/bin/python ../pets/show.py x$n $d "${spec[@]}" 2>&1 | grep -i "rror\|Trace" ; ../bl/bin/python - "$out" "$d" "$@" <<'P'
import sys; from PIL import Image,ImageDraw
o,d,*Q=sys.argv[1:]; I=[(q,Image.open(f"{d}/{q.split(':')[0]}/{int(q.split(':')[1]):03d}.jpg")) for q in Q]; w,h=I[0][1].size; c=min(4,len(I)); r=-(-len(I)//c); S=Image.new('RGB',(w*c,h*r))
for i,(q,im) in enumerate(I): S.paste(im,(i%c*w,i//c*h)); ImageDraw.Draw(S).text((i%c*w+6,i//c*h+4),q,fill='yellow')
S.save(o if o[0]=="/" else "../ai/"+o,quality=88)
P
