#!/bin/sh
# Builds build/eeprom, a boot folder that flashes the Pi 400's bootloader:
#   tools/eeprom.sh signed    a bootloader that starts only what our development key signed
#   tools/eeprom.sh plain     one that starts anything
# Then: tools/load.sh build/eeprom, and r at bench. The console says "BOOT-EEPROM: UPDATED", and the board
# resets and waits on USB. If it has that bootloader already, bench runs.
# PASSPHRASE='...' adds it to the settings, for ASPIS to open its store with by itself. Whoever has the board can
# read it there: for a board and a store that are for tests, or whose card alone may be lost.
# The bootloader flashes only what is newer than what it has, so build right before flashing. Neither writes
# OTP. If a flash fails, an SD card does it whatever the EEPROM holds: docs/rig.md.
# Makes the key, .secrets/dev.pem, if there is none. It is for development: its hash never goes in OTP.
set -eu
cd "$(dirname "$0")/.."
usbboot=${USBBOOT:-$HOME/src/usbboot}
release=$usbboot/rpi-eeprom/firmware-2711/latest/pieeprom-2026-10-30.bin
sum=6abfaea480f93da47a790f89751ed45d3af6e88ee8fb337d4eb62ad125ca3e8a
key=.secrets/dev.pem
out=build/eeprom-image
[ "${1:-}" = signed ] || [ "${1:-}" = plain ] || { echo "usage: tools/eeprom.sh signed|plain" >&2; exit 1; }
echo "$sum  $release" | shasum -a 256 -c - >/dev/null || { echo "$release: wrong checksum" >&2; exit 1; }
if [ ! -e $key ]; then
	mkdir -p -m 700 .secrets
	(umask 077 && openssl genrsa -out $key 2048)
	echo "made $key: a board that asks for signatures takes no other"
fi
# usbboot's scripts want a Python with pycryptodomex.
if [ ! -e build/venv/bin/python3 ]; then
	python3 -m venv build/venv
	build/venv/bin/pip install -q pycryptodomex
fi
PATH=$PWD/build/venv/bin:$usbboot/tools:$PATH
mkdir -p $out
# The release's own settings, with ours over them. Boot order, from the right: SD card, then USB. After a
# refused boot.img the bootloader's USB port is stuck until a reset: f, with no restarts allowed, is one.
rpi-eeprom-config "$release" | grep -v '^BOOT_UART=\|^BOOT_ORDER=' >$out/boot.conf
echo BOOT_UART=1 >>$out/boot.conf
[ -z "${PASSPHRASE:-}" ] || printf 'ASPIS_PASSPHRASE=%s\n' "$PASSPHRASE" >>$out/boot.conf
# A program that leaves 62 as the partition in the reset status gets a start over USB, though a card is there
# that boots: u at bench. The filter counts to the end, so it is the last.
usb='[partition=62]\nBOOT_ORDER=0xf3\nPARTITION=0\n'
if [ "$1" = signed ]; then
	printf "BOOT_ORDER=0xf31\nMAX_RESTARTS=0\nSIGNED_BOOT=1\n$usb" >>$out/boot.conf
	update-pieeprom.sh -c $out/boot.conf -i "$release" -o $out/pieeprom.bin -k $key >$out/log 2>&1 ||
		{ cat $out/log >&2; exit 1; }
else
	printf "BOOT_ORDER=0x31\n$usb" >>$out/boot.conf
	update-pieeprom.sh -c $out/boot.conf -i "$release" -o $out/pieeprom.bin >$out/log 2>&1 ||
		{ cat $out/log >&2; exit 1; }
fi
echo "settings:"
rpi-eeprom-config $out/pieeprom.bin
[ -e build/bench.bin ] || bench/build.sh >/dev/null
EEPROM=$out/pieeprom.bin tools/bootimg.sh build/bench.bin build/eeprom
