# все модели для игры, по 4 сразу
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c 'set -- {}; timeout 110 ../bl/bin/python game_export.py $1 /home/user/pet-arena-legends/src/shared/Creatures/$2.luau ${3:-6800} 2>&1 | grep -E "GAME|Error|line "'
