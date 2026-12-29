#!/bin/bash
# Makes all generated files anew from their tables, about 1-2 minutes. Run it after every change of a table in tools/ and commit the result.
cd "$(dirname "$0")/../.."; . tools/dev/env.sh; L=$(mktemp)
if git grep -nE "^(<<<<<<<|>>>>>>>) " -- '*.py' '*.gd' '*.txt' '*.gdshader' '*.json' | head -3 | grep .; then echo "REBUILD FAILED: a merge conflict is left"; exit 1; fi
for t in "build_animals.py" "build_food_web.py" "build_species.py" "build_coats.py" "build_korean.py $KO_FONT"; do
  "$PY" tools/$t > "$L" 2>&1 || { tail -5 "$L"; echo "REBUILD FAILED in $t"; exit 1; }; echo "$t: $(tail -1 "$L" | cut -c1-150)"
done
"$PY" tools/dev/check_faces.py
timeout 300 "$G" --headless --path . --import 2>&1 | grep ERROR | head -5
echo REBUILT
