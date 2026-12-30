#!/bin/sh
# Has the Pi 400 wait on USB, whatever it runs and whatever is in its SD card's slot: tools/to-usb.sh
# bench does that at u. ASPIS's test build restarts at reboot; if its loader then comes from the card, u there
# sends the board on, by a number that tools/eeprom.sh's settings know. Any other program needs a replug without
# the card. Gives up after 60 s.
set -eu
cd "$(dirname "$0")/.."
export LC_ALL=C # the log has octets that are no text
log=build/pi400.log
tmux has-session -t pi400 2>/dev/null || { echo "no console: run tools/console.sh first" >&2; exit 1; }
last=$(grep -aE 'Boot mode: |BL31: v|aspis loader' "$log" | tail -1)
case $last in *'Boot mode: RPIBOOT'*) exit 0 ;; esac
mark=$(($(wc -l <"$log") + 1))
heard() { tail -n +$mark "$log" | grep -aqE "$1"; }
sleep 1.2 # bench says something each second
if heard 'aspis-pi bench'; then
	tmux send-keys -t pi400 u
else
	tmux send-keys -t pi400 Enter reboot Enter
fi
n=0
until heard 'Boot mode: RPIBOOT'; do
	n=$((n + 1))
	[ $n -le 600 ] || { echo "the board doesn't wait on USB: replug it without its SD card" >&2; exit 1; }
	# The loader takes a quarter of a second, and hears what was typed since Trusted Firmware-A began. So this
	# types from before that on.
	if heard 'rsa-verify pass' && ! heard 'starting again, to wait on USB'; then
		! heard 'entering it' || { echo "the loader didn't hear it in time" >&2; exit 1; }
		for i in 1 2 3 4; do tmux send-keys -t pi400 u; sleep 0.03; done
	else
		sleep 0.1
	fi
done
