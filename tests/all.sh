#!/bin/sh
# Usage: tests/all.sh <path to godot>     Everything runs side by side; a script error counts as a failure.
cd "$(dirname "$0")/.." || exit 1
G="$1"; T=$(mktemp -d); bad=0; ps=""
run() { n=$1; shift; timeout 100 "$G" --headless --path . "$@" > "$T/$n" 2>&1 & ps="$ps $!"; }
timeout 40 "$G" --headless --path . -s tests/check_scripts.gd > "$T/0" 2>&1 || { grep -A1 -E "ERROR|BROKEN" "$T/0" | head -20; exit 1; }
timeout 60 "$G" --headless --path . -s tests/run_tests.gd -- forest > "$T/f" 2>&1 || bad=1   # measures speed, so it runs alone
run a -s tests/run_tests.gd -- food_web species ecosystem rules progress bodies world
run b -s tests/run_tests.gd -- play roles settings speed browser
run k -s tests/run_tests.gd -- camera
run l -s tests/run_tests.gd -- placement
run e -s tests/run_tests.gd -- experiments
run m -s tests/soak.gd -- 2000
run q -s tests/quit_check.gd
for s in 1 5 9; do run c$s -s tests/balance.gd -- $s 4; done
for p in $ps; do wait $p || { bad=1; echo "a job failed or ran out of time"; }; done
grep -hE "FAIL|soak:|passed|problems|ERROR|!!|ms per" $T/*
grep -q "SCRIPT ERROR" $T/* && bad=1
rm -r $T; [ $bad = 0 ] && echo ALL GOOD || echo SOMETHING FAILED; exit $bad
