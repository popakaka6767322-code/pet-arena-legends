# shots.sh увеличение высота имя...: общий набор кадров двуногого, по два существа сразу
Z=$1; CZ=$2; shift 2; cd /tmp/claude-0/s/360014489529/scratchpad/ai; i=0
for n in "$@"; do ZOOM=$Z CZ=$CZ SZ=${SZ:-400} bash frames.sh $n view/${n}_m.jpg ${AZ:-40} ${F:-Idle:0 Walk:0 Run:4 Attack:6 Attack:11 Attack:15 Attack:18 Hit:4 Cast:18 Buff:24 Ultimate:16 Ultimate:22 Faint:16 Faint:45 Walk:8} & i=$((i+1)); [ $((i%2)) = 0 ] && wait; done; wait
