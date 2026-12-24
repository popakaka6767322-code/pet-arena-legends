# one.sh модуль: лепка и отпечаток
cd "$(dirname "$0")"; export PYTHONPATH=${SRC:-..} OPENBLAS_NUM_THREADS=1; bash sc.sh $1 | grep -v "форма"; timeout 280 ${PY:-python} bake.py $1 2>&1 | grep "rror\|line \|занято\|внахл\|ТРЕ\|ПУСТО"
