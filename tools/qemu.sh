#!/bin/sh
# Runs one of ASPIS's xtask commands that boot QEMU, with two cores of the Mac kept busy:
# tools/qemu.sh boot-test devices-a72-v2, or tools/qemu.sh test --qemu --shard 1/3
# ASPIS's programs run on small shares of time, so QEMU is mostly idle, and macOS then runs it so
# slowly that ASPIS's time limits pass. The log is build/qemu.log.
set -eu
cd "$(dirname "$0")/../aspis"
PATH=/opt/homebrew/opt/rustup/bin:$PATH # brew's rustup isn't on the PATH
log=$PWD/../build/qemu.log
[ -e build/grub/BOOTAA64.EFI ] || { echo "no GRUB: see docs/building.md, ASPIS" >&2; exit 1; }
yes >/dev/null &
a=$!
yes >/dev/null &
b=$!
trap 'kill $a $b 2>/dev/null' EXIT
trap 'exit 1' INT TERM
status=0
caffeinate -is cargo xtask "$@" >"$log" 2>&1 || status=$?
tr -d '\r' <"$log" | grep -aE '^xtask: (boot test|saw|failed|no run|.* passed$)' || tail -5 "$log"
exit $status
