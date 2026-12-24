# check.sh имя...: рывки, разрывы, уход под землю (по три существа сразу)
cd /tmp/claude-0/s/360014489529/scratchpad/hq; export PYTHONPATH=../pets:../hq:../ai OPENBLAS_NUM_THREADS=1
one(){ n=$1; { ../bl/bin/python ../gen/smooth.py x$n | grep рывок | awk '{print}' | cut -c1-140; ../bl/bin/python tears.py x$n | grep -A4 "##"; ../bl/bin/python ../ai/under.py x$n | grep "^x"; } > ../ai/log/c_$n.txt 2>/dev/null; }
i=0; for n in "$@"; do one $n & i=$((i+1)); [ $((i%3)) = 0 ] && wait; done; wait
for n in "$@"; do grep "##" -A2 ../ai/log/c_$n.txt; grep "^x$n [A-Z][a-z]* {" ../ai/log/c_$n.txt | cut -c1-170; done
