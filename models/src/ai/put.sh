# put.sh имя:Файл ...: готовые кости и движения в игру, по два существа (rig.sh уже отработал)
cd /tmp/claude-0/s/360014489529/scratchpad/hq; export PYTHONPATH=../pets:../hq:../ai OPENBLAS_NUM_THREADS=1
one(){ nice ../bl/bin/python hq_export.py x${1%:*} ${1#*:} /home/user/pet-arena-legends/src/shared 2>&1 | grep "GAME\|rror" | cut -c1-200; }
export -f one; printf '%s\n' "$@" | xargs -P2 -I{} bash -c 'one {}'
