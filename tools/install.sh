#!/bin/sh
# Puts a system on the card in the Pi 400, beside the one that it starts as normal:
#   tools/install.sh build/aspis-test    writes it into the idle place, and starts it once
#   tools/install.sh keep                makes the other system the normal one, and starts it
# ASPIS keeps itself 30 s after "boot complete", if it works, and says so. keep is for what doesn't, such as bench.
# Until it is kept, any other start is the old system again: after a hang, a crash, a reboot or a replug. The store
# is one for both. The card has to be one of tools/card.py's. bench does the writing, and comes over USB.
set -eu
cd "$(dirname "$0")/.."
export LC_ALL=C # the log has octets that are no text
log=build/pi400.log
[ $# = 1 ] || { sed -n 's/^# //p' "$0" >&2; exit 2; }
heard() { tail -n +$mark "$log" | grep -aqE "$1"; }
wait_for() { # pattern, seconds
	n=0
	until heard "$1"; do
		n=$((n + 1))
		[ $n -le "$2" ] || { echo "not heard in $2 s: $1" >&2; exit 1; }
		sleep 1
	done
}
type_at_bench() { # key, what it says at the end
	mark=$(($(wc -l <"$log") + 1))
	tmux send-keys -t pi400 "$1"
	wait_for "$2: (done|stopped)" 90
	tail -n +$mark "$log" | tr -d '\r' | grep -aE 'written|refused|system|read back|failed|: (done|stopped)' | cut -c12-160
	heard "$2: done"
}
tools/bench.sh >/dev/null
if [ "$1" = keep ]; then
	tools/run.sh build/bench 'bench 1:' 90 >/dev/null
	type_at_bench N 'sd swap'
	key=r
else
	tools/card.py bench idle="$1" >/dev/null
	tools/run.sh build/card-bench 'bench 1:' 90 >/dev/null
	type_at_bench W 'sd install'
	key=t
fi
mark=$(($(wc -l <"$log") + 1))
tmux send-keys -t pi400 $key
wait_for 'boot complete|bench 1:|Boot mode: RPIBOOT|panicked|Not entering' 90
tail -n +$mark "$log" | tr -d '\r' | grep -aE 'Select partition|Bad signature|boot complete|RPIBOOT|panicked|Not entering' | cut -c12-160
