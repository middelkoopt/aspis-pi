#!/bin/sh
# Builds build/aspis, the boot folder with ASPIS, from the clone in aspis/: the kernel and the Raspberry
# Pi's initial image, then the loader, which carries the kernel and the image's digest.
# Then: tools/run.sh build/aspis 'cores online'
# The board resets itself 15 s after the loader starts, whatever runs then, and waits on USB again:
# the kernel listens for no key. Not with a store on the SD card: the loader then asks for its
# passphrase and turns that off, and only a replug helps.
set -eu
cd "$(dirname "$0")/.."
PATH=/opt/homebrew/opt/rustup/bin:$PATH # brew's rustup isn't on the PATH
out=$PWD/build
mkdir -p "$out"
run() { "$@" >"$out/aspis-build.log" 2>&1 || { tail -20 "$out/aspis-build.log" >&2; exit 1; }; }
cd aspis
run cargo xtask build --rpi4
images=$PWD/build/production
# Without debug information, 1.6 MB rather than 11.
aarch64-elf-strip --strip-debug -o "$out/kernel.elf" "$images/kernel.elf"
# A target folder of its own: xtask's builds set other flags.
export ASPIS_KERNEL_ELF="$out/kernel.elf" ASPIS_INITFS_DIGEST="$images/rpi4/initfs.sha512"
CARGO_TARGET_DIR=$PWD/target/rpi4 \
	run cargo build --locked --release -p aspis-rpi4 --features loader --target aarch64-unknown-none
aarch64-elf-objcopy -O binary target/rpi4/aarch64-unknown-none/release/aspis-rpi4 "$out/loader.bin"
cd ..
INITFS=$images/rpi4/initfs.img tools/bootimg.sh "$out/loader.bin" "$out/aspis" kernel_watchdog_timeout=15
