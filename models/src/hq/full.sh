# full.sh модуль [skip]: вся сборка существа. Большая часть лепится отдельно, остальные рядом. skip: лепку не повторять
cd "$(dirname "$0")"; export PYTHONPATH=${SRC:-../pets}; P=${PY:-../bl/bin/python}; N=$1
if [ -z "$2" ]; then set -- $($P -c "import $N as s; print(' '.join(p[0] for p in s.PARTS))"); B=$1; shift; (timeout 280 $P sculpt.py $N $B & timeout 280 $P sculpt.py $N "$@" & wait); fi
timeout 280 $P bake.py $N 2>&1 | grep -v "^Info\|render  \|^Fra\|bake  "
