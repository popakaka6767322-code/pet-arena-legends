# shim.sh имя...: тонкие обёртки, чтобы старые bake.py, rig.py и hq_export.py видели существо как x<имя>
cd "$(dirname "$0")"; for n in "$@"; do
printf 'import sys; sys.path.insert(0,"%s"); from kinds import part; globals().update(part("%s"))\n' "$PWD" $n > ../hq/x${n}2.py
printf 'import sys; sys.path.insert(0,"%s"); from kinds import make; globals().update(make("%s"))\n' "$PWD" $n > ../pets/anim_x$n.py; done
