#!/bin/sh
# Usage: tests/all.sh <path to godot>
cd "$(dirname "$0")/.." || exit 1
G="$1"; T=$(mktemp -d); bad=0
"$G" --headless --path . -s tests/run_tests.gd -- food_web ecosystem forest rules world > $T/a 2>&1 & a=$!
"$G" --headless --path . -s tests/run_tests.gd -- experiments > $T/b 2>&1 & b=$!
"$G" --headless --path . -s tests/balance.gd -- 1 6 > $T/c 2>&1 & c=$!
"$G" --headless --path . -s tests/balance.gd -- 7 6 > $T/d 2>&1 & d=$!
for p in $a $b $c $d; do wait $p || bad=1; done
grep -hE "FAIL|passed|problems|ERROR|!!|ms per" $T/a $T/b $T/c $T/d
rm -r $T; exit $bad
