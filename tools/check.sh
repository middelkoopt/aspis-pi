#!/bin/sh
# Tests and lints packages of the clone in aspis/, and prints only what failed and a total:
# tools/check.sh aspis-storage aspis-driver
# The whole output is build/check.log. Programs for the board (programs/*) aren't tested here; give
# LINT="aspis-emmc2 ..." to lint those too.
set -eu
cd "$(dirname "$0")/../aspis"
export PATH="/opt/homebrew/opt/rustup/bin:$PATH" # brew's rustup isn't on the PATH
export RUSTUP_AUTO_INSTALL=0 CARGO_TARGET_DIR="$PWD/target/rpi4"
log=$PWD/../build/check.log
packages=
for p; do packages="$packages -p $p"; done
: >"$log"
status=0
# shellcheck disable=SC2086 # the packages are words
step() {
	name=$1
	shift
	if "$@" >>"$log" 2>&1; then echo "$name: ok"; else
		echo "$name: FAILED"
		status=1
	fi
}
step format cargo fmt --all -- --check
[ -z "$packages" ] || step test cargo test --locked --no-fail-fast $packages
[ -z "$packages" ] || step lint cargo clippy --locked $packages --tests -- -D warnings
for p in ${LINT:-}; do
	step "lint $p" cargo clippy --locked --release -p "$p" --target aarch64-unknown-none -- -D warnings
done
awk '/^test result:/ { p += $4; f += $6 } END { print p + 0 " tests passed, " f + 0 " failed" }' "$log"
[ $status = 0 ] || grep -E '^error|\.\.\. FAILED|panicked at|^  (left|right):|^Diff in' -A2 "$log" | cut -c1-180 | head -60
exit $status
