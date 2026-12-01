#!/usr/bin/env python3
"""Build the repository a candidate receives. Contains ONLY what that candidate needs.

  python3 -I scripts/make_candidate_pack.py A01[,A02,...]|all  <candidate-slug>  <out-dir>

Output: <out-dir>/DTS-ASSESS-<candidate-slug>/ with the task briefs, the given schemas, empty solution files, the visible
checker and a short CLAUDE.md. Never copies facilitator/, playbook/, reference solutions or hidden tests.
"""
import re, shutil, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ids_arg, slug, out = sys.argv[1], sys.argv[2], Path(sys.argv[3])
if not re.fullmatch(r"[a-z0-9][a-z0-9-]{1,30}", slug): sys.exit("candidate slug must be lowercase letters, digits and dashes (no real names needed: use e.g. c01-2026-12)")
all_ids = sorted(p.name for p in (ROOT / "tasks").iterdir() if p.is_dir())
ids = all_ids if ids_arg == "all" else ids_arg.split(",")
for i in ids:
    if i not in all_ids: sys.exit(f"unknown task {i}; available: {', '.join(all_ids)}")
repo = out / f"DTS-ASSESS-{slug}"
if repo.exists(): sys.exit(f"{repo} already exists; refusing to overwrite")
repo.mkdir(parents=True)

for i in ids:
    d = repo / "tasks" / i; d.mkdir(parents=True)
    for f in ("TASK.md", "given.sql", "required.txt"): shutil.copyfile(ROOT / "tasks" / i / f, d / f)
    (repo / "solution").mkdir(exist_ok=True)
    (repo / "solution" / f"{i}.sql").write_text(f"-- {i} solution. Write your SQL here. It runs after tasks/{i}/given.sql on an empty database.\n-- Do not edit given.sql. Synthetic data only. No secrets.\n")
(repo / "scripts").mkdir(); (repo / "database/fixtures").mkdir(parents=True)
shutil.copyfile(ROOT / "scripts/_guard.sh", repo / "scripts/_guard.sh")
shutil.copyfile(ROOT / "database/fixtures/stub-supabase.sql", repo / "database/fixtures/stub-supabase.sql")
(repo / "scripts/run_visible.sh").write_text(r'''#!/usr/bin/env bash
# bash scripts/run_visible.sh A01     (needs a LOCAL Postgres: docker compose up -d, then export DATABASE_URL=...)
# Applies the given schema + your solution to a fresh scratch database and checks that the objects we named exist.
# Passing here does NOT mean your solution is correct: the real checks are hidden.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; . "$ROOT/scripts/_guard.sh"
id="${1:?task id, e.g. A01}"; guard_local; scratch_db
run() { psql "$scratch" -v ON_ERROR_STOP=1 -q -X "$@"; }
run -f "$ROOT/tasks/$id/given.sql" >/dev/null
if ! out="$(run --single-transaction -f "$ROOT/solution/$id.sql" 2>&1 >/dev/null)"; then echo "YOUR SOLUTION DOES NOT APPLY:"; echo "$out" | sed 's/^/  /'; exit 3; fi
bad=0
while read -r kind name; do
  [ -z "${kind:-}" ] && continue
  case "$kind" in
    table)    ok="$(run -Atc "select to_regclass('$name') is not null")";;
    function) ok="$(run -Atc "select to_regprocedure('$name') is not null")";;
    *) continue;;
  esac
  if [ "$ok" = "t" ]; then echo "ok       $kind $name"; else echo "MISSING  $kind $name"; bad=1; fi
done < "$ROOT/tasks/$id/required.txt"
[ "$bad" -eq 0 ] && echo "All named objects exist. The hidden checks decide the rest." || exit 1
''')
(repo / "scripts/run_visible.sh").chmod(0o755)
(repo / "docker-compose.yml").write_text('services:\n  db:\n    image: postgres:16\n    environment:\n      POSTGRES_PASSWORD: postgres\n    ports:\n      - "127.0.0.1:54329:5432"\n    tmpfs:\n      - /var/lib/postgresql/data\n')
(repo / ".gitignore").write_text(".env\n.env.*\n*.log\n.DS_Store\nnode_modules/\n")
(repo / "CLAUDE.md").write_text(f"""# DTS-ASSESS-{slug}: rules for this exercise (candidates and any AI assistant)

You are doing a time-boxed backend exercise. Everything here is synthetic.

1. Read `tasks/<id>/TASK.md`, then `tasks/<id>/given.sql`. Build **only** `solution/<id>.sql`. Do not edit `given.sql`, `scripts/` or any task file.
2. Use only the tables and names in the task. If something is unclear, ask the interviewer; do not guess a requirement.
3. Synthetic data only: no real names, emails, salaries, bank or tax numbers. No secrets or keys anywhere.
4. The user is always the signed-in session (`auth.uid()`), never an argument. Multi-tenant by organization on every table you create, with row-level security. Every table needs RLS and the minimum grants for the `authenticated` role.
5. Do not look for, ask for, or try to infer the hidden checks. Do not weaken or bypass any rule to make a check pass.
6. You may use an AI assistant. You are expected to explain every line you submit and why it is safe.
7. Run `bash scripts/run_visible.sh <id>` as often as you like. It only checks that the named objects exist.
8. Stop at a finished `solution/<id>.sql`. Do not push anywhere other than this repository.

Copyable instruction for Claude Code:
```
Read CLAUDE.md, tasks/<id>/TASK.md and tasks/<id>/given.sql. Plan the tables, constraints, RLS policies and functions first and show me the plan.
Then write solution/<id>.sql only. Synthetic data, no secrets. Run scripts/run_visible.sh <id>. Explain the security decisions. Do not edit any other file.
```
""")
(repo / "README.md").write_text(f"""# DTS-ASSESS-{slug}

Time-boxed backend exercise: {', '.join(ids)}.

```sh
docker compose up -d
export DATABASE_URL=postgresql://postgres:postgres@localhost:54329/postgres
bash scripts/run_visible.sh {ids[0]}
```

Read `CLAUDE.md` first, then `tasks/{ids[0]}/TASK.md`. You write one file per task in `solution/`.
This repository is private and temporary. Anything you write is submitted to Druthion under the agreement you signed before the session.
""")
(repo / ".github/workflows").mkdir(parents=True)
(repo / ".github/workflows/ci.yml").write_text(f"""name: visible-check
on: [push]
permissions:
  contents: read
jobs:
  visible:
    runs-on: ubuntu-latest
    timeout-minutes: 10
    services:
      postgres:
        image: postgres:16
        env: {{ POSTGRES_PASSWORD: postgres }}
        ports: ["5432:5432"]
        options: >-
          --health-cmd "pg_isready -U postgres" --health-interval 5s --health-timeout 5s --health-retries 10
    env:
      DATABASE_URL: postgresql://postgres:postgres@localhost:5432/postgres
    steps:
      - uses: actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683 # v4.2.2
        with: {{ persist-credentials: false }}
      - run: for i in {" ".join(ids)}; do bash scripts/run_visible.sh $i || true; done
""")
shutil.copyfile(ROOT / ".gitleaks.toml", repo / ".gitleaks.toml")
print(f"built {repo} with {', '.join(ids)}")
