#!/bin/sh
# Makes the boot folder tools/load.sh loads: a program of ours under Trusted Firmware-A.
# tools/bootimg.sh <program.bin> <folder> [config.txt line]...
# INITFS=<file> adds an initial image, which the firmware puts at 128 MiB in RAM.
# EEPROM=<file> adds a bootloader, which the one on the board flashes (tools/eeprom.sh).
# Everything is signed with the development key; a board that doesn't ask for that ignores it.
# The same files give the same boot.img, whenever and wherever it is made, with the same mtools: the dates,
# the volume's number, the files' order and the size are fixed. Not with EEPROM, whose date has to be new.
set -eu
export LC_ALL=C # the order of *
prog=$(realpath "$1")
initfs=${INITFS:+$(realpath "$INITFS")}
eeprom=${EEPROM:+$(realpath "$EEPROM")}
digest=build/usbboot/tools/rpi-eeprom-digest
mkdir -p "$2"
out=$(realpath "$2")
shift 2
cd "$(dirname "$0")/.."
key=.secrets/dev.pem
[ -e $key ] || { echo "no $key to sign with: tools/eeprom.sh makes one" >&2; exit 1; }
tools/firmware.sh
tools/tfa.sh
tools/usbboot.sh
fw=build/firmware files=$out/files
rm -rf "$files" "$out/boot.img" "$out/boot.sig"
mkdir -p "$files/overlays"
cp "$prog" "$files/program.bin"
cp build/bl31.bin "$fw/start4.elf" "$fw/fixup4.dat" "$fw/bcm2711-rpi-400.dtb" "$fw/bcm2711-rpi-4-b.dtb" "$files/"
cp "$fw/overlays/disable-bt.dtbo" "$fw/overlays/overlay_map.dtb" "$fw/overlays/README" "$files/overlays/"
cat >"$files/config.txt" <<'CFG'
arm_64bit=1
armstub=bl31.bin
enable_gic=1
kernel=program.bin
enable_uart=1
uart_2ndstage=1
dtoverlay=disable-bt
disable_overscan=1
CFG
if [ -n "$initfs" ]; then
	cp "$initfs" "$files/initfs.img"
	echo 'initramfs initfs.img 0x8000000' >>"$files/config.txt"
fi
if [ -n "$eeprom" ]; then
	cp "$eeprom" "$files/pieeprom.upd"
	"$digest" -c 2711 -i "$eeprom" -o "$files/pieeprom.sig"
fi
for line; do echo "$line" >>"$files/config.txt"; done
# The bootloader takes everything in one FAT image, boot.img, of 180 MB at most; loose files over USB
# stop after start4.elf. It is as many times 4 MiB as the files need, with 512 KiB to spare, and 8 MiB at least,
# which FAT16 needs: the bootloader reads all of it and checks its signature, 7 MB of it a second.
octets=$(cat "$files"/*.* "$files"/overlays/* | wc -c)
sectors=$(((octets / 1024 + 512 + 4095) / 4096 * 8192))
[ $sectors -ge 16384 ] || sectors=16384
[ $sectors -le 65536 ] && cluster=2 || cluster=8
# mtools takes this for the time now, and writes local time. 2026-01-01, which nothing reads.
export SOURCE_DATE_EPOCH=1767225600 TZ=UTC0
mformat -C -i "$out/boot.img" -T $sectors -h 8 -s 32 -c $cluster -N 41535049 ::
mcopy -i "$out/boot.img" "$files"/*.* ::
mmd -i "$out/boot.img" ::overlays
mcopy -i "$out/boot.img" "$files"/overlays/* ::overlays
unset TZ
rm -r "$files"
"$digest" -k $key -i "$out/boot.img" -o "$out/boot.sig"
printf 'boot_ramdisk=1\nuart_2ndstage=1\n' >"$out/config.txt"
# rpiboot wants a first stage in the folder, though a Pi whose bootloader asks (BOOT_ORDER 3) is
# sent none. Empty, because the ones in usbboot flash the EEPROM.
: >"$out/bootcode4.bin"
ls -l "$out"
