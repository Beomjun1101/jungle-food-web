# Where the tools live. Use:  . tools/dev/env.sh     then  $G --headless --path . ...   and  $PY tools/build_animals.py
export JUNGLE_TOOLS="${JUNGLE_TOOLS:-$HOME/.jungle-tools}"
export G="$JUNGLE_TOOLS/Godot_v4.8-stable_linux.x86_64"
export PY="$JUNGLE_TOOLS/venv/bin/python"
export KO_FONT="$JUNGLE_TOOLS/NotoSansKR_400Regular.ttf"
export NODE_PATH="$JUNGLE_TOOLS/node/node_modules"
export LP_NUM_THREADS="${LP_NUM_THREADS:-2}"
