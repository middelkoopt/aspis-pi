#!/bin/sh
# Loads a boot folder and listens: tools/run.sh <folder> <pattern> [seconds, 60 if not given]
# Succeeds once the console shows the pattern (grep -E); either way prints what the program and
# Trusted Firmware-A said, without the bootloader's own log. Types reboot first, which resets a board that
# runs a test build of ASPIS, or bench, which takes the r alone; one that is waiting on USB needs nothing,
# and any other needs a replug or its watchdog.
set -eu
cd "$(dirname "$0")/.."
export LC_ALL=C # the log has octets that are no text
log=build/pi400.log
tmux has-session -t pi400 2>/dev/null || { echo "no console: run tools/console.sh first" >&2; exit 1; }
mark=$(($(wc -l <"$log") + 1))
tools/load.sh "$1" &
load=$!
trap 'kill $load 2>/dev/null || true' EXIT
sleep 1
tmux send-keys -t pi400 reboot Enter
heard=1 n=0
while [ $n -lt "${3:-60}" ]; do
	# From this load's BL31 on, so that what ran before doesn't count.
	said=$(tail -n +$mark "$log" | tr -d '\r' | sed -n '/BL31: v/,$p')
	if echo "$said" | grep -aqE "$2"; then
		heard=0
		break
	fi
	n=$((n + 1))
	sleep 1
done
sleep 1
tail -n +$mark "$log" | tr -d '\r' | sed -n '/BL31: v/,$p' | cut -c12-200
[ $heard = 0 ] || {
	tail -n +$mark "$log" | grep -aoE 'Bad signature.*|not found: boot.sig' >&2 || true
	echo "not heard in ${3:-60} s: $2" >&2
}
exit $heard
