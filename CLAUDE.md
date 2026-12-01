# DTS-ASSESS: rules for Core and AI assistants working on this repository

This is the **assessment template and facilitator repository**. It holds reference solutions and hidden tests. It is **Core-only**.

1. Never copy anything from `facilitator/` or `playbook/` into a candidate pack or any other repository. Candidate packs are built only by `scripts/make_candidate_pack.py`, and `tests/test_assess.py` fails if any facilitator line leaks.
2. Every task must have: `TASK.md`, `given.sql`, `required.txt` (candidate-visible); `reference.sql`, `hidden_test.sql`, `notes.md` (facilitator). `bash scripts/verify_reference.sh` must pass: the reference passes the hidden test and an empty solution fails it.
3. Synthetic data only. Task schemas are `a01…a10`; never the real table names. No secrets. No real emails (use `example.com`).
4. Scripts only ever touch a LOCAL Postgres and refuse anything else (`scripts/_guard.sh`). Never point `DATABASE_URL` at a hosted project.
5. When you change a task's wording, change the hidden test and reference in the same pull request, and say in the PR what a candidate could now do differently.
6. Do not weaken a hidden test to make a candidate or reference pass.
