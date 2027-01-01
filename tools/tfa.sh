#!/bin/sh
# Builds Trusted Firmware-A's bl31.bin for the Pi 4 family into build/bl31.bin, pinned: v2.16.0, by commit,
# which it fetches, and by the checksum of what comes out. Does nothing if it's there. The source, 76 MB, is
# in build/tfa while it builds, and stays there only if that fails. The checksum holds for brew's
# aarch64-elf-gcc 16.2.0; another compiler may give other bytes, and then somebody has to look and change it here.
# On a Mac it needs brew's make and aarch64-elf-gcc, and the cross-compiler's
# archiver and objcopy named: by default TF-A picks up the Mac's, and the link fails.
# Erratum 1319367 is of every Cortex-A72, and TF-A leaves its workaround off for this board: without
# it, a speculative address translation while EL3 switches worlds can leave a wrong TLB entry.
# A release build says nothing if it crashes. DEBUG=1, with debug for release in the path below and the
# checksum it then has, prints the registers, which may hold a key.
set -eu
commit=87cc230066271910096e025cf07376dba6c361d8
sum=5fd3419aacdfa677eddc9fb9e732f2b54282095945b57d3fa457115d2f173b83
cd "$(dirname "$0")/.."
out=$PWD/build
src=$out/tfa/source
right() { echo "$sum  $1" | shasum -a 256 -c - >/dev/null 2>&1; }
right "$out/bl31.bin" && exit 0
rm -rf "$out/tfa"
mkdir -p "$src"
git -C "$src" init -q
git -C "$src" fetch -q --depth 1 https://github.com/TrustedFirmware-A/trusted-firmware-a.git $commit
git -C "$src" checkout -q $commit
git -C "$src" submodule update -q --init --depth 1 contrib/dtc
# With neither the time nor what git calls the commit in it.
gmake -C "$src" -j4 PLAT=rpi4 DEBUG=0 ERRATA_A72_1319367=1 CROSS_COMPILE=aarch64-elf- AR=aarch64-elf-gcc-ar \
	OC=aarch64-elf-objcopy OD=aarch64-elf-objdump BUILD_STRING=87cc230 \
	'BUILD_MESSAGE_TIMESTAMP="from a pinned commit"' BUILD_BASE="$out/tfa" bl31 >"$out/tfa.log" 2>&1 ||
	{ tail -20 "$out/tfa.log" >&2; exit 1; }
built=$out/tfa/rpi4/release/bl31.bin
right "$built" || {
	echo "$built: wrong checksum, $(shasum -a 256 "$built" | cut -d' ' -f1), by $(aarch64-elf-gcc --version | head -1)" >&2
	exit 1
}
cp "$built" "$out/bl31.bin"
rm -rf "$out/tfa"
ls -l "$out/bl31.bin"
