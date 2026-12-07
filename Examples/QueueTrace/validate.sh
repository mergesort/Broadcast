#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || ! -f $1 ]]; then
	printf 'Usage: %s /path/to/tla2tools.jar\n' "$0" >&2
	exit 64
fi

tlc_jar="$(cd -- "$(dirname -- "$1")" && pwd)/$(basename -- "$1")"
example_dir=$(cd -- "$(dirname -- "$0")" && pwd)
work_dir=$(mktemp -d "${TMPDIR:-/tmp}/broadcast-queue-trace.XXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT
cp "$example_dir"/{Queue,QueueTrace}.{tla,cfg} "$work_dir/"

run_tlc() (
	cd -- "$work_dir"
	java -jar "$tlc_jar" -workers 1 "$1"
)

expect_acceptance() {
	local module=$1 description=$2
	if ! run_tlc "$module" > "$work_dir/tlc.log" 2>&1; then
		cat "$work_dir/tlc.log" >&2
		return 1
	fi
	printf '%s\n' "$description"
}

expect_rejection() {
	local invariant=$1 description=$2
	if run_tlc QueueTrace > "$work_dir/tlc.log" 2>&1; then
		printf 'TLC accepted a trace that should violate %s.\n' "$invariant" >&2
		return 1
	fi
	if ! grep -Fq "Invariant $invariant is violated" "$work_dir/tlc.log"; then
		cat "$work_dir/tlc.log" >&2
		return 1
	fi
	printf '%s\n' "$description"
}

expect_acceptance Queue 'Queue model passed.'

swift run --package-path "$example_dir" QueueTrace valid > "$work_dir/valid.ndjson"
cp "$work_dir/valid.ndjson" "$work_dir/trace.ndjson"
expect_acceptance QueueTrace 'TLC accepted the valid Swift trace.'

swift run --package-path "$example_dir" QueueTrace wrong-item > "$work_dir/trace.ndjson"
expect_rejection TraceMatchesModel 'TLC rejected the wrong-item completion.'

sed '$d' "$work_dir/valid.ndjson" > "$work_dir/trace.ndjson"
expect_rejection TraceIsComplete 'TLC rejected the trace missing its end marker.'
