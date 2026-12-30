#!/bin/sh
# Usage: tests/all.sh <path to godot>     Four jobs at a time; a script error counts as a failure.
cd "$(dirname "$0")/.." || exit 1
G="$1"
if [ "$2" = job ]; then    # one line of the list, called from below
	T=$3; n=$(echo "$4" | tr -c 'a-z0-9\n' _); s=$(date +%s)
	timeout 400 "$G" --headless --path . -s $4 > "$T/out$n" 2>&1 || echo "$4: failed or ran out of time" >> "$T/bad"
	grep -qE "passed|problems|closing with" "$T/out$n" || echo "$4: ended without a result" >> "$T/bad"
	echo "$(($(date +%s) - s)) s  $4" >> "$T/times"; exit 0
fi
T=$(mktemp -d); bad=0
echo "Suite logs: $T"
timeout 40 "$G" --headless --path . -s tests/check_scripts.gd > "$T/0" 2>&1 || { grep -A1 -E "ERROR|BROKEN" "$T/0" | head -20; exit 1; }
sh "$0" "$G" job "$T" "tests/run_tests.gd -- forest"      # measures speed, so it runs alone
# The 22-role journey simulates every stride. Keep the same 400 s limit
# without competing with three other running forests on smaller machines.
sh "$0" "$G" job "$T" "tests/run_tests.gd -- roles/0/2"
xargs -P 4 -d '\n' -I{} sh "$0" "$G" job "$T" "{}" <<L
tests/soak.gd -- 2000
tests/run_tests.gd -- camera/0/3
tests/run_tests.gd -- camera/1/3
tests/run_tests.gd -- camera/2/3
tests/run_tests.gd -- placement
tests/run_tests.gd -- burrow flight motion
tests/run_tests.gd -- population expedition_menu expedition nests
tests/run_tests.gd -- roles/1/2
tests/run_tests.gd -- abilities
tests/run_tests.gd -- session
tests/run_tests.gd -- saves
tests/run_tests.gd -- practice
tests/run_tests.gd -- growing
tests/run_tests.gd -- hits
tests/run_tests.gd -- tongue hud screens trails lessons
tests/run_tests.gd -- wild sky
tests/run_tests.gd -- remains
tests/run_tests.gd -- river language
tests/run_tests.gd -- mouth
tests/run_tests.gd -- help
tests/run_tests.gd -- small repairs signs
tests/run_tests.gd -- footing
tests/run_tests.gd -- drink
tests/balance.gd -- 1 4
tests/balance.gd -- 5 4
tests/balance.gd -- 9 4
tests/run_tests.gd -- experiments
tests/run_tests.gd -- play
tests/menus.gd
tests/run_tests.gd -- food_web species ecosystem rules progress bodies
tests/run_tests.gd -- world settings speed browser
tests/quit_check.gd
L
grep -hE "FAIL|soak:|passed|problems|ERROR|!!|ms per" "$T"/out* | grep -vE "resources still in use|Pages in use|RID allocations"
sort -rn "$T/times" | head -6
[ -f "$T/bad" ] && { cat "$T/bad"; bad=1; }
grep -q "SCRIPT ERROR" "$T"/out* && bad=1
if [ "$bad" = 0 ]; then rm -r "$T"; echo ALL GOOD
else echo "SOMETHING FAILED. Logs retained in $T"; fi
exit $bad
