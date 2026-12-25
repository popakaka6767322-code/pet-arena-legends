# redo.sh имя...: пересборка, пол и рывки (по два)
cd /tmp/claude-0/s/360014489529/scratchpad/hq; export PYTHONPATH=../pets:../hq:../ai OPENBLAS_NUM_THREADS=1
one(){ nice bash ../ai/rig.sh $1 > ../ai/log/rr_$1.txt 2>&1; nice ../bl/bin/python ../ai/under.py x$1 2>&1 | grep "^x" > ../ai/log/u2_$1.txt; nice ../bl/bin/python ../gen/smooth.py x$1 | grep рывок | awk -v n=$1 '{print n,$2,$5,$6}' > ../ai/log/s_$1.txt; }
export -f one; printf '%s\n' "$@" | xargs -P${P:-2} -I{} bash -c 'one {}'
