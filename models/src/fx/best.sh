# best.sh : ролик лучших ударов: записать заново под именем v_<существо>, снять кадры 24..118 в 640x360
cd /tmp/claude-0/s/360014489529/scratchpad/fx; while read -r n l a b k f; do
  bash reca.sh $n $l $a $b $k $f > r_$n.txt 2>&1 < /dev/null; rm -rf plates/$n out/$n
  bash scene.sh $n $l 640 360 4 $(seq -s, 24 118) 4 > s_$n.txt 2>&1 < /dev/null
  LIVE=1 SIZE=640x360 node shoot.js live out/$n plates/$n film_$n.json < /dev/null > /dev/null; date +"%H:%M $n готово $(ls out/$n | wc -l)"
done < best.txt; echo ВСЁ
