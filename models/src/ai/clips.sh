# clips.sh имя ... : кадры движений для ролика -> ai/clip/<имя>/<Движение>/NNN.jpg
cd /tmp/claude-0/s/360014489529/scratchpad/hq; export PYTHONPATH=../pets:../hq:../ai OPENBLAS_NUM_THREADS=1 NUMBA_NUM_THREADS=1
one(){ n=$1; FIT=1 AZ=${AZ:-38} SZ=640 TEX=x${n}2 ../bl/bin/python ../pets/show.py x$n ../ai/clip/$n Walk=1 Run=1 Attack=1 Cast=1 Ultimate=1 2>&1 | grep "rror\|FIT\|готово"; }
export -f one; printf '%s\n' "$@" | xargs -P${P:-1} -I{} bash -c 'one {}'
