#!/bin/sh
# Deletes what ASPIS's builds and tests leave in aspis/ and in each of worktrees/:
#   tools/clean.sh        the disk images of runs in QEMU, 13 GB after the whole suite. Nothing needs them
#   tools/clean.sh all    all else that a build makes again too, 50 GB and more: the next builds take longer, once
# What a build doesn't make stays: GRUB, which takes Docker, and the fuzzers' corpus, findings and records.
# Our own build/ isn't touched. tools/suite.sh ends with the first, if all passed.
set -eu
cd "$(dirname "$0")/.."
case ${1:-} in
'') busy='qemu-system-aarch64' ;;
all) busy='qemu-system-aarch64|cargo|rustc' ;;
*) echo "usage: tools/clean.sh [all]" >&2; exit 2 ;;
esac
if pgrep -lx "$busy" >&2; then
	echo "not cleaned: these still run" >&2
	exit 1
fi
for tree in aspis worktrees/*; do
	[ -d "$tree/xtask" ] || continue # no checkout of ASPIS
	rm -rf "$tree/build/boot-test" "$tree"/build/run-*
	[ "${1:-}" = all ] || continue
	rm -rf "$tree/target" "$tree/fuzz/target" "$tree"/build/fuzz/target*
	for made in "$tree"/build/*; do
		case ${made##*/} in grub | fuzz | fuzz-kernel) ;; *) rm -rf "$made" ;; esac
	done
done
echo "cleaned, $(df -g . | awk 'END { print $4 }') GB free"
