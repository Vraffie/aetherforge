#!/usr/bin/env bash
# Balance tools. Run from anywhere; saves go to a throwaway home folder.
#   tools/balance.sh table [out.csv]            the live numbers as a table
#   tools/balance.sh pace <out.jsonl> [k=v ..]  automated campaigns, one JSON line each
#   tools/balance.sh report <runs.jsonl>        run lengths against the targets
#   tools/balance.sh compare <before> <after>   two pacing logs side by side
#   tools/balance.sh check                      the same input must give the same output
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
command -v godot >/dev/null || { echo "godot not found" >&2; exit 2; }
here="$PWD"
work="$(mktemp -d "${TMPDIR:-/tmp}/aetherforge-balance.XXXXXX")"
export HOME="$work/home" XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config"
export XDG_CACHE_HOME="$work/cache" XDG_STATE_HOME="$work/state"
mkdir -p "$HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME"
uids() { git -C "$root" ls-files -z --others --exclude-standard -- '*.uid' | sort -z; }
uids > "$work/uids.before"
# Remove only the .uid files this run created, then the throwaway folder.
cleanup() {
	uids > "$work/uids.after"
	comm -z -13 "$work/uids.before" "$work/uids.after" | (cd "$root" && xargs -0 -r rm --)
	rm -rf -- "$work"
}
trap cleanup EXIT

full() { case "$1" in /*) echo "$1" ;; *) echo "$here/$1" ;; esac; }
# run <script> <arguments...>; fails on any script error.
run() {
	local script="$1" rc=0
	shift
	godot --headless --path "$root" --script "res://$script" -- "$@" > "$work/log" 2>&1 || rc=$?
	if [ "$rc" -ne 0 ] || grep -qE 'SCRIPT ERROR:|Parse Error:|ERROR:' "$work/log"; then
		tail -n 20 "$work/log" >&2
		return 1
	fi
}
show() { grep -v '^Godot Engine' "$work/log" | sed '/./,$!d'; }

[ -d "$root/.godot" ] || godot --headless --path "$root" --editor --import > "$work/import.log" 2>&1

verb="${1:-}"
[ $# -gt 0 ] && shift
case "$verb" in
table)
	if [ $# -gt 0 ]; then run tools/balance_table.gd "$(full "$1")"; else run tools/balance_table.gd; fi
	show
	;;
pace)
	[ $# -gt 0 ] || { echo "pace needs an output file" >&2; exit 2; }
	out="$(full "$1")"
	shift
	# Defaults first, so any of them can be given again.
	run tools/pacing.gd campaign policy=active,handoff seeds=77,1,5 hours=12 cycles=8 target=30 "$@"
	grep '^{' "$work/log" > "$out"
	run tools/balance_report.gd "$out"
	show
	;;
report)
	[ $# -eq 1 ] || { echo "report needs one pacing log" >&2; exit 2; }
	run tools/balance_report.gd "$(full "$1")"
	show
	;;
compare)
	[ $# -eq 2 ] || { echo "compare needs two pacing logs" >&2; exit 2; }
	run tools/balance_report.gd "$(full "$1")" "$(full "$2")"
	show
	;;
check)
	for pass in 1 2; do
		run tools/balance_table.gd "$work/table$pass"
		run tools/pacing.gd campaign policy=handoff seeds=77 hours=1 cycles=2 target=30
		grep '^{' "$work/log" > "$work/pace$pass"
	done
	cmp "$work/table1" "$work/table2"
	cmp "$work/pace1" "$work/pace2"
	# One campaign must not change the next one in the same process.
	run tools/pacing.gd campaign policy=handoff seeds=77,77 hours=1 cycles=2 target=30
	[ "$(grep '^{' "$work/log" | uniq | wc -l)" -eq 1 ] || { echo "FAIL: a campaign changed the one after it" >&2; exit 1; }
	echo "PASS: same table and same pacing line, across and within runs"
	;;
*)
	sed -n '2,7p' "$0" >&2
	exit 2
	;;
esac
