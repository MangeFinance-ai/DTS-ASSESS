# Interview playbook: backend task sessions

Owner: Core. Audience: facilitators only (this repository is Core-only, see README). Ten sessions, one backend task each, covering 11 of the 14 services.

## 1. The ten sessions

| Session | Task | Service(s) | Time box | What it proves | Matching squad repo / micro-tasks |
|---|---|---|---|---|---|
| 1 | A01 Who may do what? | platform, gateway (authorization step) | 75 min | RLS, `SECURITY DEFINER`, session identity, additive roles | DTS-DEV-Platform (IAM stories) |
| 2 | A02 Immutable invoices | books | 90 | Multi-tenant tables, US/IN entities, gapless numbering, immutability | DTS-DEV-Books (AR) |
| 3 | A03 Posting to the ledger | ledger | 90 | Double entry, idempotency, reversal, immutability | DTS-DEV-Books (`N-GL`) |
| 4 | A04 Rule versions | payroll | 90 | Effective dating, maker-checker, "missing rule blocks" | DTS-DEV-Payroll `PR-M01`, `PR-M03/04` |
| 5 | A05 Pay run approval | payroll | 90 | State machine, no self-approval, uniqueness with cancellation | DTS-DEV-Payroll `PAY-M01`, `PAY-M03` |
| 6 | A06 Approved time + event | people, automation (outbox) | 90 | Ownership rules, exactly-once events | DTS-DEV-People `N-TIME` |
| 7 | A07 Hiring pipeline | scout | 90 | Stage rules, append-only history, personal-data masking | DTS-DEV-People (Scout) |
| 8 | A08 Protected documents | documents | 75 | Versioning, safe paths, self-only access | DTS-DEV-Platform / Payroll `DOC-M01` |
| 9 | A09 AR aging + proposals | reporting, banking | 75 | One definition of overdue, aggregation, "proposal, never payment" | DTS-DEV-Books (reporting/banking) |
| 10 | A10 AI budget + audit | ai | 75 | Quotas, audit without content, session identity | DTS-DEV-AI |

**Not covered:** `learning`, `industry`, and the gateway's non-database half (routing, rate limiting). Add sessions 11–12 if you want them: a learning-assignment task is the natural next one; `industry` is a design exercise, not a database one.

A candidate sits **one** session (pick the task closest to the role). Ten sessions = ten different candidates or ten rounds of a bench. They are practice slices modelled on real stories, with synthetic schemas `a01…a10`: they are not production code and are not written against the real tables.

## 2. Before the session (facilitator, 20 minutes)

1. **Agreement signed first.** NDA plus an assignment of rights in anything written during the session. Have your counsel confirm the wording; this playbook is not legal advice. No agreement, no session.
2. Build the pack: `python3 -I scripts/make_candidate_pack.py A04 c07-2026-12 /tmp/packs` (use a code like `c07-2026-12`, not the person's name). It contains only that task.
3. Create a private repository `DTS-ASSESS-c07-2026-12` in the organization, push the pack, give the candidate **write on that repository only** (a collaborator, not an org member). Never give access to `DTS-ASSESS` itself.
4. Check the candidate's machine or yours: Docker running, `docker compose up -d`, `bash scripts/run_visible.sh A04` prints "MISSING" (that is correct before they start).
5. Open `playbook/RUBRIC.md` and the task's `facilitator/<id>/notes.md`.

## 3. During the session (90 minutes)

| Minutes | What happens |
|---|---|
| 0–5 | Welcome. Explain: synthetic data, one file, AI assistants allowed, you must explain your code. |
| 5–10 | Candidate reads `TASK.md` and `given.sql`; asks questions. Answer scope questions; never hint at hidden checks. |
| 10–70 | Build. Watch how they plan, whether they ask about tenant and role rules, how they use the AI assistant. Do not rescue. |
| 70–80 | Candidate stops and pushes `solution/<id>.sql`. |
| 80–90 | You run the hidden checks (below) and walk the result with them; ask the questions in `notes.md`. |

## 4. Grading (facilitator only)

```sh
git clone <candidate repo> /tmp/cand && cd <DTS-ASSESS checkout>
export DATABASE_URL=postgresql://postgres:postgres@localhost:54329/postgres   # a LOCAL throwaway database
bash scripts/grade.sh A04 /tmp/cand/solution/A04.sql
```

`PASS` means every hidden check passed. `FAIL` prints the first failing check, which is your feedback. `SOLUTION DOES NOT APPLY` means the SQL has an error. Then score with `playbook/RUBRIC.md`.

## 5. After the session

1. Record the score and notes in your hiring system (not in this repository).
2. **Nothing from the candidate repository is merged anywhere automatically.** If you want to use an approach, Core reviews it, re-implements or imports it as a *proposal* into the matching squad repository (`supabase/migrations/`), and it follows the normal pull-request path. The QA owner (Havi) tests it from the integration branch, not from the candidate repository.
3. Delete the candidate repository and remove the collaborator after the debrief (keep a hash of the submitted file if you need a record).
4. If the candidate is hired, they join the squad repository with normal access; the assessment repository is never reused.

## 6. Decisions for the owner

- Whether these practice slices are enough, or whether candidates should later build against the real story specs (needs the agreement above to be in place, and Core to prepare a reduced spec per candidate). The practice slices are safer and faster; real specs are more directly useful.
- Whether AI assistants stay allowed (the playbook assumes yes, with the explain-every-line rule).
- Who is the second facilitator for grading (two people should agree on the score).
