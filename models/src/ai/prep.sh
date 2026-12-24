# prep.sh имя...: лёгкая сетка и отпечаток текстур
cd /tmp/claude-0/s/360014489529/scratchpad/ai; export PYTHONPATH=../pets:../hq:../ai OPENBLAS_NUM_THREADS=1; mkdir -p log
for n in "$@"; do Z=1024; case $n in p_*) Z=$(../bl/bin/python -c "from aikit import conf; print(conf('$n').Z)");; esac; bash shim.sh $n; ../bl/bin/python mk.py $n > log/$n.txt 2>&1; (cd ../hq; timeout 400 ../bl/bin/python bake.py x${n}2 $Z >> ../ai/log/$n.txt 2>&1); echo "$n $(grep -h 'кусков\|светится\|занято\|rror' log/$n.txt | tr '\n' ' ' | cut -c1-260)" >> log/all.txt; done
