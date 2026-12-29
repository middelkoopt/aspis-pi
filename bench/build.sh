#!/bin/sh
# Builds build/bench, the boot folder tools/load.sh loads. Arguments are lines for its config.txt.
set -eu
cd "$(dirname "$0")"
mkdir -p ../build
aarch64-elf-gcc -O2 -Wall -Wextra -ffreestanding -nostdlib -mgeneral-regs-only -mstrict-align \
	-fpie -static -Wl,-Ttext=0,-e,_start,--no-warn-rwx-segments -o ../build/bench.elf \
	start.S bench.c usb.c sd.c gpt.c
# Linked for 0 and run at 0x80000, with nothing to relocate it: a table of addresses would be wrong.
if aarch64-elf-readelf -SW ../build/bench.elf | grep -q ' \.got '; then
	echo "bench.elf has a .got: declare the symbols it holds hidden" >&2
	exit 1
fi
aarch64-elf-objcopy -O binary ../build/bench.elf ../build/bench.bin
../tools/bootimg.sh ../build/bench.bin ../build/bench "$@"
