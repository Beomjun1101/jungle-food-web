#!/bin/bash
# Picture of up to 10 species (ids as in data/species.json), side view above, front view below:   bash tools/dev/sheet.sh out.png <id> ...
cd "$(dirname "$0")/../.."; . tools/dev/env.sh; out=$(realpath -m "$1"); shift
timeout 240 xvfb-run -a -s "-screen 0 1600x1200x24" "$G" --path . --rendering-method gl_compatibility --audio-driver Dummy -s tools/dev/species_sheet.gd -- "$out" "$@" 2>&1 | grep -E "saved|ERROR" | head
