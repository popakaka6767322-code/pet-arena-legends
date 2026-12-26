# reca.sh имя Локация A B бок стихия [miss] : запись сцены стихии, бьёт бок 1 или 2
cd /tmp/claude-0/s/360014489529/scratchpad/fx; export PATH=$PATH:$PWD/../tools/bin; mkdir -p ../world/arena/film_$1
C=$(cd ../world; OUT=arena/film_$1/$2.json ASPECT=1.7778 python3 arena.py $2 $3 $4); P=${C%@*}; P=${P/>/,}; lune run rec film_$1.json film $5:${7:-storm}:$6:scene $3 $4 "$P" x 30
