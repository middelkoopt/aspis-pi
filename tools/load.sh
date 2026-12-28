#!/bin/sh
# Loads a boot folder into the Pi 400 over USB: tools/load.sh build/hello
# The Pi must be waiting ("BCM2711 Boot"): replug its USB-C cable when asked. Gives up after 15
# minutes. The transfer's log is build/rpiboot.log.
set -eu
cd "$(dirname "$0")/.."
echo "waiting for the Pi 400: replug its USB-C cable if it is running something"
rpiboot -v -d "$1" >build/rpiboot.log 2>&1 &
pid=$!
trap 'kill $pid 2>/dev/null' INT TERM
n=0
while kill -0 $pid 2>/dev/null; do
	n=$((n + 1))
	[ $n -le 900 ] || { kill $pid; echo "no Pi within 15 minutes" >&2; exit 1; }
	sleep 1
done
grep -aq 'Done: boot.img' build/rpiboot.log || { grep -av '^libusb_bulk' build/rpiboot.log | tail -5 >&2; exit 1; }
echo "loaded $1"
