#!/bin/sh
# Builds build/aspis, the boot folder with ASPIS, from the clone in aspis/, whose own build makes the Raspberry
# Pi's initial image and the loader, which carries the kernel and the image's digest.
# Then: tools/run.sh build/aspis 'cores online'
# The kernel listens for no key, so the board needs a replug afterwards.
#
# tools/aspis.sh test builds build/aspis-test, a test build of the same: its root server takes commands on
# the console, such as help and reboot, so it needs none.
#
# ASPIS=<folder> builds from another checkout of it, such as a worktree.
#
# In both the firmware's watchdog resets a board whose loader hangs within 15 s. ASPIS has its own after that.
set -eu
cd "$(dirname "$0")/.."
case ${1:-} in
'') flavor=production suffix='' option='' ;;
test) flavor=test suffix=-test option=--test-build ;;
*) echo "usage: tools/aspis.sh [test]" >&2; exit 2 ;;
esac
PATH=/opt/homebrew/opt/rustup/bin:$PATH # brew's rustup isn't on the PATH
out=$PWD/build
mkdir -p "$out"
aspis=${ASPIS:-aspis}
(cd "$aspis" && cargo xtask build --rpi4 $option) >"$out/aspis-build.log" 2>&1 ||
	{ tail -20 "$out/aspis-build.log" >&2; exit 1; }
images=$aspis/build/$flavor/rpi4
INITFS=$images/initfs.img tools/bootimg.sh "$images/loader.bin" "$out/aspis$suffix" kernel_watchdog_timeout=15
