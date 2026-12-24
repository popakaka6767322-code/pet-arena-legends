# rig.sh имя...: скелет, веса, движения
cd /tmp/claude-0/s/360014489529/scratchpad/hq; export PYTHONPATH=../pets:../hq:../ai OPENBLAS_NUM_THREADS=1
for n in "$@"; do bash ../ai/shim.sh $n; ../bl/bin/python ../pets/rig.py x$n > ../ai/log/r_$n.txt 2>&1; grep "под\|опущ\|rror\|CUT" ../ai/log/r_$n.txt | cut -c1-160 | tr '\n' ';'; echo " <- $n"; done
