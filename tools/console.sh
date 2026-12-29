#!/bin/sh
# The Pi 400's serial console, logged to build/pi400.log, in tmux session pi400 (leave: Ctrl-b, d).
# Starts it if it isn't running, on the first USB serial adapter there is: its name says which port it is
# in. tools/console.sh [device]
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
if ! tmux has-session -t =pi400 2>/dev/null; then
	[ $# -gt 0 ] || set -- /dev/cu.usbserial-*
	[ -e "$1" ] || { echo "no serial adapter: $1" >&2; exit 1; }
	tmux new-session -d -s pi400 "tio --baudrate 115200 --timestamp --timestamp-format iso8601 --log \
--log-append --log-file '$PWD/build/pi400.log' $1"
fi
exec tmux attach -t =pi400
