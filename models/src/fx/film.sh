# film.sh имя Локация Существо Существо ход,ход...: видео боя с живыми существами (W, H - размер кадра)
cd /tmp/claude-0/s/360014489529/scratchpad/fx; export PATH=$PATH:$PWD/../tools/bin W=${W:-960} H=${H:-540}; D=../world/arena/film_$1; mkdir -p $D plates/$1
C=$(cd ../world; OUT=arena/film_$1/$2.json ASPECT=$(python3 -c "print($W/$H)") python3 arena.py $2 $3 $4); P=${C%@*}; P=${P/>/,}
lune run rec film_$1.json film $5 $3 $4 "$P" x 30
rm -f plates/$1/*; SPP=${SPP:-7} FILM=$PWD/film_$1.json OUT_DIR=plates/$1 STEP=${STEP:-2} ../bl/bin/python ../world/world.py $D/$2.json $D/t.jpg $W $H "$C" 2>&1 | grep "кадр\|rror\|line"
