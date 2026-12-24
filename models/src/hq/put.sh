# put.sh модуль Файл: кости, сетка, текстуры и движения в игру
cd "$(dirname "$0")"; export PYTHONPATH=${SRC:-../pets}; P=${PY:-../bl/bin/python}; $P $PYTHONPATH/rig.py $1 2>&1 | grep "RIG\|rror" | cut -c1-60; $P hq_export.py $1 $2 ${OUT:-/home/user/pet-arena-legends/src/shared} 2>&1 | grep "GAME\|rror"
