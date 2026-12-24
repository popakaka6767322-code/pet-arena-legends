# zoom.sh выход Z CZ азимут имя:Клип:кадр ...: крупные планы разных существ одним листом
O=$1; Z=$2; CZ=$3; AZ=$4; shift 4; cd /tmp/claude-0/s/360014489529/scratchpad/ai; i=0; L=""
for x in "$@"; do n=${x%%:*}; f=${x#*:}; o=view/z_${n}_${f/:/_}.jpg; L="$L $o"; (ZOOM=$Z CZ=$CZ SZ=560 bash frames.sh $n $o $AZ $f >/dev/null 2>&1) & i=$((i+1)); [ $((i%4)) = 0 ] && wait; done; wait
../bl/bin/python - $O $L <<'P'
import sys; from PIL import Image
I=[Image.open(f) for f in sys.argv[2:]]; w,h=I[0].size; c=4; o=Image.new('RGB',(w*c,h*-(-len(I)//c)))
for i,x in enumerate(I): o.paste(x,(w*(i%c),h*(i//c)))
o.save(sys.argv[1],quality=88)
P
