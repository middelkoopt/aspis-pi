#!/bin/sh
# The last boot of ASPIS on the console, on one screen: tools/boot.sh [pattern]
# With a pattern (grep -E), those lines of it instead. Seconds are from the kernel's first line.
set -eu
cd "$(dirname "$0")/.."
log=build/pi400.log
start=$(grep -an 'aspis loader .* at EL' "$log" | tail -1 | cut -d: -f1)
[ -n "$start" ] || { echo "no boot of ASPIS in $log" >&2; exit 1; }
wanted=${1:-'loader: .*(card|Not entering|exception)|cores online|panic(ked|:)|gate is open|: ready|: ended|not started|starts without|no partition|no disk|formatted|mounted|passphrase|failed|boot complete|BL31: v'}
tail -n +"$start" "$log" | tr -d '\r' | awk -v wanted="$wanted" '
	{ split(substr($1, 13, 12), t, ":"); now = t[1] * 3600 + t[2] * 60 + t[3] }
	/\] boot: / && !kernel { kernel = now }
	$0 ~ wanted {
		line = $0
		sub(/^\[[^]]*\] /, "", line)
		if (kernel) printf "%6.1f  %s\n", now - kernel, substr(line, 1, 150)
		else printf "     -  %s\n", substr(line, 1, 150)
	}'
