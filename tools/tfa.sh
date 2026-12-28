#!/bin/sh
# Builds Trusted Firmware-A's bl31.bin for the Pi 4 family from ~/src/trusted-firmware-a into
# build/bl31.bin. On a Mac it needs brew's make and aarch64-elf-gcc, and the cross-compiler's
# archiver and objcopy named: by default TF-A picks up the Mac's, and the link fails.
# Erratum 1319367 is of every Cortex-A72, and TF-A leaves its workaround off for this board: without
# it, a speculative address translation while EL3 switches worlds can leave a wrong TLB entry.
set -eu
src=${TFA:-$HOME/src/trusted-firmware-a}
cd "$(dirname "$0")/.."
mkdir -p build/tfa
out=$PWD/build
[ -e "$src/contrib/dtc/libfdt" ] || git -C "$src" submodule update --init --depth 1 contrib/dtc
gmake -C "$src" -j4 PLAT=rpi4 DEBUG=1 ERRATA_A72_1319367=1 CROSS_COMPILE=aarch64-elf- AR=aarch64-elf-gcc-ar \
	OC=aarch64-elf-objcopy OD=aarch64-elf-objdump BUILD_BASE="$out/tfa" bl31 >"$out/tfa.log" 2>&1 ||
	{ tail -20 "$out/tfa.log" >&2; exit 1; }
cp "$out/tfa/rpi4/debug/bl31.bin" "$out/bl31.bin"
ls -l "$out/bl31.bin"
