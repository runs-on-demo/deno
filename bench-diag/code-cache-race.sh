#!/bin/bash
# Reproduces Deno's "Error using code cache: database disk image is malformed"
# (upstream-candidates.md, row 2): several deno processes start at once on a DENO_DIR that does
# not exist yet, and one deletes the cache database another is creating.
#
# usage: code-cache-race.sh <rounds> <parallel> <fresh|keepdir>
#   fresh:   every round starts on a DENO_DIR that does not exist (the race)
#   keepdir: the directory is made first (our workaround: no deletes expected)
# Needs `deno` on the PATH. Each round gets a new directory under a temp folder, whose path is
# printed at the end; nothing is deleted.
set -u
rounds=${1:?rounds}; parallel=${2:?parallel}; mode=${3:?fresh or keepdir}
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/deno-code-cache-race.XXXXXX")
out="$work/out"; mkdir -p "$out"
for i in $(seq 1 "$rounds"); do
  dir="$work/deno-dir-$i"
  [ "$mode" = keepdir ] && mkdir -p "$dir"
  # Two waves on the same directory: the second shows whether a broken database stays broken.
  for wave in 1 2; do
    for p in $(seq 1 "$parallel"); do
      DENO_DIR="$dir" deno run -A -L trace --unsafe-proto "$here/main.cjs" > "$out/$i-w$wave-$p.txt" 2>&1 &
    done
    wait
  done
done
count() { grep -l "$1" "$out"/*.txt 2>/dev/null | wc -l | tr -d ' '; }
rounds_with() { grep -l "$1" "$out"/*.txt 2>/dev/null | sed -E 's|.*/([0-9]+)-w.*|\1|' | sort -u | wc -l | tr -d ' '; }
echo "runs: $(ls "$out" | wc -l | tr -d ' ')"
echo "code cache deleted and retried: $(count "v8_code_cache_v2', deleting and retrying") runs"
echo "any cache database deleted and retried: $(count "deleting and retrying") runs"
echo "\"malformed\": $(count malformed) runs, in $(rounds_with malformed) of $rounds rounds"
echo "\"Error using code cache\": $(count "Error using code cache") runs"
echo "output kept in $work"
