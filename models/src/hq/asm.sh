# asm.sh Имя метка окрас режим
cd /tmp/claude-0/s/360014489529/scratchpad/hq; PATH=$PATH:../tools/bin; timeout 60 lune run asm.luau ../PetArenaLegends.rbxl asm_$1$2 $1 "$3" "$4" 2>&1 | grep -v "^\[Stack" | cut -c1-300 && [ -f asm_$1$2/data.json ] && timeout 100 ../bl/bin/python asm.py asm_$1$2 asm_$1$2.png ${AZ:-34} ${SZ:-700} >/dev/null 2>asm_$1$2.err; tail -1 asm_$1$2.err
