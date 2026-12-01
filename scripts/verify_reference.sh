#!/usr/bin/env bash
# CI + facilitators: proves every hidden test (a) passes for the reference solution and (b) FAILS for an empty solution,
# so a test can never be vacuous.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
fail=0; empty="$(mktemp)"; echo "-- empty" > "$empty"
for d in tasks/A*/; do
  id="$(basename "$d")"
  if bash scripts/grade.sh "$id" "facilitator/$id/reference.sql" >/tmp/v_ref.$$ 2>&1; then echo "ok   $id reference passes"; else echo "BAD  $id reference FAILS"; cat /tmp/v_ref.$$; fail=1; fi
  if bash scripts/grade.sh "$id" "$empty" >/dev/null 2>&1; then echo "BAD  $id empty solution PASSES (test is vacuous)"; fail=1; else echo "ok   $id empty solution fails"; fi
done
rm -f "$empty" /tmp/v_ref.$$
exit $fail
