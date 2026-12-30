#!/bin/sh
# Writes a system into the bootloader's partition of the card in the Pi 400, and starts it from there:
#   tools/install.sh build/aspis-test
# The store on the card stays. The card has to be one of tools/card.py's. bench comes over USB, with the system in
# its boot.img, and writes it. Afterwards the board starts from the card.
set -eu
cd "$(dirname "$0")/.."
export LC_ALL=C # the log has octets that are no text
log=build/pi400.log
bench/build.sh >/dev/null
tools/card.py "$1" bench
tools/run.sh build/card-bench 'bench 1:' 90 | tail -1
mark=$(($(wc -l <"$log") + 1))
tmux send-keys -t pi400 W
n=0
until tail -n +$mark "$log" | grep -aqE 'sd install: (done|stopped)'; do
	n=$((n + 1))
	[ $n -le 90 ] || { echo "bench didn't finish within 90 s" >&2; exit 1; }
	sleep 1
done
tail -n +$mark "$log" | tr -d '\r' | grep -aE 'writing |written|install|refused|failed|no partition' | cut -c12-160
tail -n +$mark "$log" | grep -aq 'sd install: done'
tmux send-keys -t pi400 r
