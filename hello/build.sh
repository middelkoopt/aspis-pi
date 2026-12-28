#!/bin/sh
# Builds build/hello, the boot folder tools/load.sh loads.
set -eu
cd "$(dirname "$0")"
../tools/firmware.sh
[ -e ../build/bl31.bin ] || ../tools/tfa.sh
fw=../build/firmware out=../build/hello
rm -rf "$out" && mkdir -p "$out/overlays"
aarch64-elf-gcc -O2 -Wall -Wextra -ffreestanding -nostdlib -mgeneral-regs-only -mstrict-align \
	-fpie -static -Wl,-Ttext=0,-e,_start,--no-warn-rwx-segments -o ../build/hello.elf start.S hello.c
# Linked for 0 and run at 0x80000, with nothing to relocate it: a table of addresses would be wrong.
if aarch64-elf-readelf -SW ../build/hello.elf | grep -q ' \.got '; then
	echo "hello.elf has a .got: declare the symbols it holds hidden" >&2
	exit 1
fi
aarch64-elf-objcopy -O binary ../build/hello.elf "$out/hello.bin"
cp "$fw/start4.elf" "$fw/fixup4.dat" "$fw/bcm2711-rpi-400.dtb" "$fw/bcm2711-rpi-4-b.dtb" "$out/"
cp ../build/bl31.bin "$out/"
cp "$fw/overlays/disable-bt.dtbo" "$fw/overlays/overlay_map.dtb" "$fw/overlays/README" "$out/overlays/"
cat >"$out/config.txt" <<'CFG'
arm_64bit=1
armstub=bl31.bin
enable_gic=1
kernel=hello.bin
enable_uart=1
uart_2ndstage=1
dtoverlay=disable-bt
CFG
# The bootloader takes everything in one FAT image, boot.img; loose files over USB stop after
# start4.elf.
files=$out/files
mkdir "$files" && mv "$out"/*.elf "$out"/*.dat "$out"/*.dtb "$out"/*.bin "$out/config.txt" "$out/overlays" "$files/"
mformat -C -i "$out/boot.img" -T 32768 -h 8 -s 32 -c 2 ::
mcopy -s -i "$out/boot.img" "$files"/* ::
rm -r "$files"
printf 'boot_ramdisk=1\nuart_2ndstage=1\n' >"$out/config.txt"
# rpiboot wants a first stage in the folder, though a Pi whose bootloader asks (BOOT_ORDER 3) is
# sent none. Empty, because the ones in usbboot flash the EEPROM.
: >"$out/bootcode4.bin"
ls -l "$out"
