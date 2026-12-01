#!/usr/bin/env bash
# FACILITATOR ONLY.  bash scripts/grade.sh A01 path/to/candidate/solution/A01.sql
# Applies the given schema, then the candidate's solution, then runs the hidden test. Exit 0 = all hidden checks pass.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; . "$ROOT/scripts/_guard.sh"
id="${1:?task id, e.g. A01}"; sol="${2:?path to the candidate solution .sql}"
guard_local; scratch_db
run() { psql "$scratch" -v ON_ERROR_STOP=1 -q -X "$@"; }
run -f "$ROOT/tasks/$id/given.sql" >/dev/null
if ! run --single-transaction -f "$sol" >/dev/null 2>/tmp/grade_sol_err.$$; then echo "SOLUTION DOES NOT APPLY:"; sed 's/^/  /' /tmp/grade_sol_err.$$; rm -f /tmp/grade_sol_err.$$; exit 3; fi
rm -f /tmp/grade_sol_err.$$
if out="$(cat "$ROOT/facilitator/_harness.sql" "$ROOT/facilitator/$id/hidden_test.sql" | run -f - 2>&1)"; then echo "PASS $id"; else echo "FAIL $id"; echo "$out" | grep -E "ERROR|ASSERT|DETAIL|CONTEXT" | sed 's/^/  /' | head -8; exit 1; fi
