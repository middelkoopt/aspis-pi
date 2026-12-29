#!/bin/sh
# Builds build/hello, the boot folder tools/load.sh loads. Arguments are lines for its config.txt.
set -eu
cd "$(dirname "$0")"
mkdir -p ../build
aarch64-elf-gcc -O2 -Wall -Wextra -ffreestanding -nostdlib -mgeneral-regs-only -mstrict-align \
	-fpie -static -Wl,-Ttext=0,-e,_start,--no-warn-rwx-segments -o ../build/hello.elf start.S hello.c sd.c
# Linked for 0 and run at 0x80000, with nothing to relocate it: a table of addresses would be wrong.
if aarch64-elf-readelf -SW ../build/hello.elf | grep -q ' \.got '; then
	echo "hello.elf has a .got: declare the symbols it holds hidden" >&2
	exit 1
fi
aarch64-elf-objcopy -O binary ../build/hello.elf ../build/hello.bin
../tools/bootimg.sh ../build/hello.bin ../build/hello "$@"
