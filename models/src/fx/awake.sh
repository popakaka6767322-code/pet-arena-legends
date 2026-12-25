# awake.sh имя Локация Существо Стихия до после: показ пробуждения (до и после - ступени, 0 = обычное)
cd /tmp/claude-0/s/360014489529/scratchpad/fx; export PATH=$PATH:$PWD/../tools/bin OPENBLAS_NUM_THREADS=1 W=${W:-960} H=${H:-540}; D=../world/arena/film_$1; mkdir -p $D plates/$1 out/$1
C=$(python3 - $2 $3 $5 $6 $D <<'P'
import sys,json,math,re,os
loc,sp,a,b,D=sys.argv[1:]; os.chdir('../world'); sys.path.insert(0,'.'); os.environ['OUT']=f'{D[9:]}/{loc}.json'; import arena
c=arena.make(loc,sp,sp); J=json.load(open(os.environ['OUT'])); full=lambda q: sp if q=='0' else f'{sp}+{q}'; J['pets']=[[full(q),0,0,0,math.atan2(3,-1.8),1] for q in (a,b)]; json.dump(J,open(os.environ['OUT'],'w'))
h=arena.front(sp)[0]*{'0':1,'1':1.1,'2':1.2}[b]; d=max(13,h*2.35); print(f'0,{h*.45+d*.24:.2f},{d:.2f}>0,{h*.5:.2f},0@34.6')
P
); P=${C%@*}; P=${P/>/,}; sz=(1 1.1 1.2)
lune run rec film_$1.json awaken $4 $3 $3 "$P" ${sz[$5]}:${sz[$6]} 30
rm -f plates/$1/*; SPP=${SPP:-7} FILM=$PWD/film_$1.json OUT_DIR=plates/$1 STEP=${STEP:-2} ../bl/bin/python ../world/world.py $D/$2.json $D/t.jpg $W $H "$C" 2>&1 | grep "кадр\|rror\|line"
