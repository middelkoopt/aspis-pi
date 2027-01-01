#!/bin/sh
# Builds build/bench, the boot folder tools/load.sh loads, from ASPIS's tools/rpi4/bench, so aspis/ has to be
# on a branch that has it. Arguments are lines for its config.txt.
# ASPIS=<folder> builds from another checkout, such as a worktree.
set -eu
cd "$(dirname "$0")/.."
src=${ASPIS:-aspis}/tools/rpi4/bench
[ -e "$src/bench.c" ] || { echo "no $src: that checkout's branch doesn't have it" >&2; exit 1; }
mkdir -p build
aarch64-elf-gcc -O2 -Wall -Wextra -ffreestanding -nostdlib -mgeneral-regs-only -mstrict-align \
	-fpie -static -Wl,-Ttext=0,-e,_start,--no-warn-rwx-segments -o build/bench.elf \
	"$src/start.S" "$src/bench.c" "$src/usb.c" "$src/sd.c" "$src/gpt.c"
# Linked for 0 and run at 0x80000, with nothing to relocate it: a table of addresses would be wrong.
if aarch64-elf-readelf -SW build/bench.elf | grep -q ' \.got '; then
	echo "bench.elf has a .got: declare the symbols it holds hidden" >&2
	exit 1
fi
aarch64-elf-objcopy -O binary build/bench.elf build/bench.bin
tools/bootimg.sh build/bench.bin build/bench "$@"
