# quick.sh имя Локация A B бок стихия кадры [miss] : записать и сразу показать лист
cd /tmp/claude-0/s/360014489529/scratchpad/fx; bash reca.sh $1 $2 $3 $4 $5 $6 $8 > r_$1.txt 2>&1; tail -n 2 r_$1.txt; SPP=2 bash look.sh $1 $2 "$7" 400 2>&1 | tail -n 1
