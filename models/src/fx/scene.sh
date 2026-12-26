# scene.sh имя Локация W H SPP кадры|all частей: рендер записи film_<имя>.json с живой камерой
cd /tmp/claude-0/s/360014489529/scratchpad/fx; export OPENBLAS_NUM_THREADS=1 FILMER=filmscene.py SPP=$5 FILM=$PWD/film_$1.json OUT_DIR=plates/$1; mkdir -p plates/$1; [ "$6" = all ] || export ONLY=$6; N=${7:-1}
for i in $(seq 0 $((N-1))); do PART=$i/$N ../bl/bin/python ../world/world.py ../world/arena/film_$1/$2.json /tmp/x.jpg $3 $4 "0,8,16>0,3,0@20" 2>&1 | grep "кадр\|rror\|line" & done; wait
