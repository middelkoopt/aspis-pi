#!/bin/sh
# Fetches what we use of Raspberry Pi's usbboot and rpi-eeprom into build/usbboot, pinned by commit and
# checksum: the script that signs, the two that put settings into a bootloader, and the Pi 4's bootloader
# of 2026-10-30. Does nothing if it's there. The scripts are in tools/, as in a clone of usbboot, so the
# folder does as USBBOOT for ASPIS's own tools/rpi4.
set -eu
cd "$(dirname "$0")/.."
github=https://raw.githubusercontent.com/raspberrypi
usbboot=$github/usbboot/7def881b7caade5044528a886d5d7c84b64d9ec3
eeprom=$github/rpi-eeprom/47a606a66c49b27ab0b2e0eeb94b83af7c2dfb0b
out=build/usbboot
mkdir -p "$out/tools"
while read -r sum file url; do
	if ! echo "$sum  $out/$file" | shasum -a 256 -c - >/dev/null 2>&1; then
		curl -sSfL -m 60 -o "$out/$file.part" "$url"
		echo "$sum  $out/$file.part" | shasum -a 256 -c - >/dev/null || { echo "$file: wrong checksum" >&2; exit 1; }
		mv "$out/$file.part" "$out/$file"
	fi
done <<SUMS
2885e3603f9d89995cf5b033f2a616bd1e932547c1d3cffff1ad98e427996a03 tools/rpi-eeprom-digest $eeprom/rpi-eeprom-digest
1374a5ac161fca898b1010a882c71e10153ac2723258c3b9d2e34d5cc1a7ee74 tools/rpi-eeprom-config $eeprom/rpi-eeprom-config
0dfd637dbd944dd626ccfa8bd331e306f876fe826c87785458b9443a129d90b1 tools/update-pieeprom.sh $usbboot/tools/update-pieeprom.sh
6abfaea480f93da47a790f89751ed45d3af6e88ee8fb337d4eb62ad125ca3e8a pieeprom.bin $eeprom/firmware-2711/latest/pieeprom-2026-10-30.bin
SUMS
chmod +x "$out"/tools/*
