#!/bin/sh
# Builds build/aspis, the boot folder with ASPIS, from the clone in aspis/: the kernel and the Raspberry
# Pi's initial image, then the loader, which carries the kernel and the image's digest.
# Then: tools/run.sh build/aspis 'cores online'
# The board resets itself 15 s after the loader starts, whatever runs then, and waits on USB again:
# the kernel listens for no key. Not with a store on the SD card: the loader then asks for its
# passphrase and turns that off, and only a replug helps.
#
# tools/aspis.sh test builds build/aspis-test, a test build of the same: its root server takes commands on
# the console, such as help and reboot, so it needs neither. test.boot has the kernel start ASPIS rather
# than its own tests, and test.on-panic=halt has it stop after a panic, not call for QEMU.
set -eu
cd "$(dirname "$0")/.."
case ${1:-} in
'') flavor=production suffix='' option='' config=kernel_watchdog_timeout=15 arguments='' ;;
test) flavor=test suffix=-test option=--test-build config='' arguments='test.boot test.on-panic=halt' ;;
*) echo "usage: tools/aspis.sh [test]" >&2; exit 2 ;;
esac
PATH=/opt/homebrew/opt/rustup/bin:$PATH # brew's rustup isn't on the PATH
out=$PWD/build
mkdir -p "$out"
run() { "$@" >"$out/aspis-build.log" 2>&1 || { tail -20 "$out/aspis-build.log" >&2; exit 1; }; }
cd aspis
run cargo xtask build --rpi4 $option
images=$PWD/build/$flavor
# Without debug information, 1.6 MB rather than 11.
aarch64-elf-strip --strip-debug -o "$out/kernel$suffix.elf" "$images/kernel.elf"
# A target folder of its own: xtask's builds set other flags.
export ASPIS_KERNEL_ELF="$out/kernel$suffix.elf" ASPIS_INITFS_DIGEST="$images/rpi4/initfs.sha512"
export ASPIS_COMMAND_LINE="$arguments"
CARGO_TARGET_DIR=$PWD/target/rpi4 \
	run cargo build --locked --release -p aspis-rpi4 --features loader --target aarch64-unknown-none
aarch64-elf-objcopy -O binary target/rpi4/aarch64-unknown-none/release/aspis-rpi4 "$out/loader$suffix.bin"
cd ..
INITFS=$images/rpi4/initfs.img tools/bootimg.sh "$out/loader$suffix.bin" "$out/aspis$suffix" $config
