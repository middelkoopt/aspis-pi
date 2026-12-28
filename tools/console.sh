#!/bin/sh
# The Pi 400's serial console, logged to build/pi400.log, in tmux session pi400 (leave: Ctrl-b, d).
# Starts it if it isn't running. tools/console.sh [device]
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
tmux has-session -t pi400 2>/dev/null ||
	tmux new-session -d -s pi400 "tio --baudrate 115200 --timestamp --timestamp-format iso8601 --log \
--log-append --log-file '$PWD/build/pi400.log' ${1:-/dev/cu.usbserial-10}"
exec tmux attach -t pi400
