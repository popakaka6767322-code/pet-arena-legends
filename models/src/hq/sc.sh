# sc.sh модуль [части]: лепит детали существа по три сразу
cd "$(dirname "$0")"; export PYTHONPATH=${SRC:-..} OPENBLAS_NUM_THREADS=1; P=${PY:-python}; N=$1; shift; [ -z "$1" ] && { set -- $($P -c "import $N as s; print(' '.join(p[0] for p in s.PARTS))"); rm -f hi/${N}_*; }
printf '%s\n' "$@" | xargs -P3 -I{} timeout 280 $P sculpt.py $N {} 2>&1 | grep -v "^  File\|^    "
