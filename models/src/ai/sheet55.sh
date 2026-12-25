# sheet55.sh: вырезанные существа для общего листа -> ai/cut/<имя>.png
cd /tmp/claude-0/s/360014489529/scratchpad/hq; export PYTHONPATH=../pets:../hq:../ai OPENBLAS_NUM_THREADS=1 NUMBA_NUM_THREADS=1; mkdir -p ../ai/cut
one(){ n=$1; CUT=1 AZ=${AZ:-32} SZ=760 ZOOM=1.25 CZ=3.4 TEX=x${n}2 ../bl/bin/python ../pets/show.py x$n ../ai/cut/_$n Idle=1:7-7 2>&1 | grep -i rror; mv ../ai/cut/_$n/Idle/007.png ../ai/cut/$n.png; rm -r ../ai/cut/_$n; }
export -f one; printf '%s\n' "$@" | xargs -P${P:-1} -I{} bash -c 'one {}'
