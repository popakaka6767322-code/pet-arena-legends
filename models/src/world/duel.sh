# duel.sh выход Локация Существо Существо: снимок боя (W, H - размер кадра)
cd /tmp/claude-0/s/360014489529/scratchpad/world; W=${W:-1280}; H=${H:-720}; D=arena/$(basename $1 .jpg); mkdir -p $D; export OUT=$D/$2.json ASPECT=$(python3 -c "print($W/$H)")
C=$(python3 arena.py $2 $3 $4); echo "$2 $C"; timeout 250 ../bl/bin/python world.py $OUT $1 $W $H "$C" 2>&1 | grep -i "rror"
