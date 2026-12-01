# A07 — Hiring pipeline that protects candidate data (Scout)

**Time box:** 90 minutes · **Services practised:** scout · **Skills:** stage rules, append-only history, personal data

## Situation
Recruiters move applications through fixed stages. Candidate contact details are personal data: only recruiters may read them. Everyone else in the organization may see a **masked** directory entry.

## You are given
`tasks/A07/given.sql`: organizations, memberships, role assignments, jobs and candidates (name, email, phone). The recruiter role is `RECRUITER`. `a07.candidate` has no protection yet: that is part of your task. Do not change the given tables' columns.

## You build (`solution/A07.sql`)
1. Protect `a07.candidate`: only members who hold `RECRUITER` in the candidate's organization can read it. The app role is `authenticated`; app users never write candidates.
2. A view `a07.candidate_directory` with exactly these columns: `id`, `display_name`, `masked_email`.
   - `display_name`: initials of each name part, like `J. S.` for `Jane Smith`.
   - `masked_email`: first letter + `***@` + the domain, like `j***@example.com`.
   - Any member of the organization can read it, and sees **only their own organization's** rows. No phone, no full email, no full name.
3. `a07.application`: `id`, `organization_id`, `candidate_id`, `job_id` (both must belong to the organization), `stage` (`applied` | `screen` | `interview` | `offer` | `hired` | `rejected`, default `applied`). A candidate can apply once per job.
4. `a07.move_stage(p_application uuid, p_to text) returns void`: needs `RECRUITER`. Allowed moves only: `applied → screen → interview → offer → hired` one step at a time, and `applied | screen | interview | offer → rejected`. No skipping, no going back, nothing leaves `hired` or `rejected`. Nobody changes `stage` any other way.
5. `a07.stage_history` (`id`, `application_id`, `from_stage`, `to_stage`, `changed_by` from the session, `changed_at`): one row per move, **append-only** (never updated or deleted, by anyone).
6. Row-level security by organization for everything you add.

## Rules
Synthetic data only. No secrets. One solution file.

## How we judge
Hidden checks cover each move, skipping/backwards, roles, history, masking format, what the directory leaks, cross-organization access, and direct writes.
