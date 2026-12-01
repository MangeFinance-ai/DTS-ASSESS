# DTS-ASSESS: backend assessment tasks and facilitator kit (Core only)

Ten time-boxed backend tasks (A01–A10) for live interviews: multi-tenant, US and India, role-based, synthetic. Each candidate gets their own temporary repository containing **only the task they sit**.

> **Access:** keep this repository private with access for `dts-core` and the owners only. GitHub read access shows every folder, so it holds the reference solutions and hidden tests and must never be shared with candidates or squads. Candidates only ever see `DTS-ASSESS-<code>` repositories built from it.

## Quick start

```sh
docker run -d --name dts-pg -e POSTGRES_PASSWORD=postgres -p 127.0.0.1:54329:5432 postgres:16
export DATABASE_URL=postgresql://postgres:postgres@localhost:54329/postgres
bash scripts/verify_reference.sh                       # proves all 10 tasks: reference passes, empty solution fails
python3 -m unittest discover -s tests                  # structure + no-leak tests
python3 -I scripts/make_candidate_pack.py A04 c07-2026-12 /tmp/packs   # what a candidate receives
bash scripts/grade.sh A04 /path/to/candidate/solution/A04.sql          # hidden checks
```

## What is here

| Path | Contents | Visible to candidates? |
|---|---|---|
| `tasks/A01…A10/` | `TASK.md`, `given.sql`, `required.txt` | Yes, only the task they sit |
| `facilitator/A01…A10/` | `reference.sql`, `hidden_test.sql`, `notes.md`; `_harness.sql` | **No** |
| `playbook/` | Ten-session plan, before/during/after checklist, `RUBRIC.md` | **No** |
| `scripts/` | `make_candidate_pack.py`, `grade.sh`, `verify_reference.sh`, `_guard.sh` | Pack builder output only |
| `tests/` | Structure and leak tests (CI) | No |

Start with `playbook/INTERVIEW-PLAYBOOK.md`.

## Rules for changing tasks

See `CLAUDE.md`. Short version: change task text, reference and hidden test together; keep everything synthetic; `verify_reference.sh` and the leak tests must pass.
