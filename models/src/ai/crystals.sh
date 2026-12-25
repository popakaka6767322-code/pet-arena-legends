# crystals.sh: кристаллы всем существам, четыре процесса
cd /tmp/claude-0/s/360014489529/scratchpad/hq; export OPENBLAS_NUM_THREADS=1; T=../star/aw
cut -d' ' -f1 ../ai/names.txt | sort | split -n r/4 - $T/n_; for q in $T/n_??; do OUT=$q.luau ../bl/bin/python ../ai/crystals.py $(cat $q) > $q.log 2>&1 & done; wait
(head -2 $T/n_aa.luau; echo 'return {'; cat $T/n_??.luau | grep -v '^--\|^return\|^}$'; echo '}') > ${GAME:-/home/user/pet-arena-legends}/src/shared/Crystals.luau; cat $T/n_??.log | tr '\n' ' '; grep -c '= {' ${GAME:-/home/user/pet-arena-legends}/src/shared/Crystals.luau
