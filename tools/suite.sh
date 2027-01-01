#!/bin/sh
# Runs ASPIS's whole suite on the clone in aspis/, for hours, one part at a time:
#   tools/suite.sh                all parts
#   tools/suite.sh host3 qemu1    only those, such as what failed
# Results are in build/suite/results.txt, and each part's log beside it. A part that fails doesn't stop the
# rest; each has a deadline, and none runs with less than 8 GB free. Not in parallel: some tests have time
# limits, which a busy Mac misses. The fuzz parts need cargo-fuzz once: cargo xtask fuzz install, in aspis/.
set -u
cd "$(dirname "$0")/.."
export PATH="/opt/homebrew/opt/rustup/bin:$PATH" # brew's rustup isn't on the PATH
caffeinate -is -w $$ &
out=$PWD/build/suite
results=$out/results.txt
only=" $* "
mkdir -p "$out"
free() { df -g . | awk 'END { print $4 }'; }
echo "commit $(git -C aspis rev-parse --short HEAD), $(date '+%F %T'), $(free) GB free" >"$results"
part() { # name, minutes at most, folder, command...
	name=$1 min=$2 dir=$3
	shift 3
	[ "$only" = "  " ] || case $only in *" $name "*) ;; *) return ;; esac
	[ "$(free)" -ge 8 ] || { echo "$name: NOT RUN, $(free) GB free" >>"$results"; return; }
	start=$(date +%s) full=
	(cd "$dir" && exec timeout -k 30 "${min}m" "$@") >"$out/$name.log" 2>&1 &
	pid=$!
	trap 'kill $pid 2>/dev/null; echo "$name: stopped" >>"$results"; exit 1' INT TERM
	while kill -0 $pid 2>/dev/null; do
		[ "$(free)" -ge 8 ] || { full=", stopped: disk nearly full"; kill $pid; break; }
		sleep 5
	done
	wait $pid
	status=$?
	case $status in
	0) verdict=passed ;;
	124) verdict="FAILED, over its $min minutes" ;;
	*) verdict="FAILED, status $status$full" ;;
	esac
	echo "$name: $verdict, $((($(date +%s) - start) / 60)) min, $(free) GB free" >>"$results"
}
part fuzz-build 30 aspis cargo xtask fuzz build entropy-core
part fuzz-replay 20 aspis cargo xtask fuzz replay entropy-core
for i in 1 2 3 4; do part host$i 75 aspis cargo xtask test --host --shard $i/4; done
part lint 45 aspis cargo xtask lint
for i in 1 2 3; do part qemu$i 180 . tools/qemu.sh test --qemu --shard $i/3; done
# What QEMU leaves may say why a part failed.
grep -qE 'FAILED|NOT RUN' "$results" || tools/clean.sh >>"$results" 2>&1
echo "end $(date '+%F %T')" >>"$results"
cat "$results"
