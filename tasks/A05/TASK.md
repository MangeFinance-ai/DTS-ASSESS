# A05 — A pay run that cannot approve itself (Payroll run, approval)

**Time box:** 90 minutes · **Services practised:** payroll · **Skills:** state machines, maker-checker, uniqueness rules

## Situation
A payroll run moves through stages. The person who prepared a run must never be the one who approves it, and an approved run is frozen.

## You are given
`tasks/A05/given.sql`: organizations, memberships, role assignments and legal entities. Roles that matter: `PAYROLL_PREPARER` and `PAYROLL_ADMIN`. Do not change it.

## You build (`solution/A05.sql`)
1. `a05.payroll_run`: `id`, `organization_id`, `legal_entity_id` (must belong to the organization), `period_start date`, `period_end date` (after the start), `status` (`draft` | `calculated` | `approved` | `posted` | `cancelled`, default `draft`), `prepared_by` (the creator, set automatically from the session), `approved_by`, `approved_at`.
   - **One non-cancelled run per legal entity and period start.** A cancelled run does not block a new one.
   - An approved or posted run always has an `approved_by` different from `prepared_by` (enforced in the database).
2. `a05.advance_run(p_run uuid, p_to text) returns void`: the only way to change `status`. Allowed moves:
   - `draft → calculated`, `calculated → draft` (returned for rework), `draft|calculated → cancelled`: need role `PAYROLL_PREPARER` **or** `PAYROLL_ADMIN`.
   - `calculated → approved`: need `PAYROLL_ADMIN`, and the caller must **not** be the preparer. Records `approved_by`/`approved_at`.
   - `approved → posted`: need `PAYROLL_ADMIN`.
   - Everything else raises an error (skipping a stage, going back from approved/posted, touching a cancelled run, cancelling after approval).
3. App users can create runs (they cannot choose `prepared_by` or `status`), read their organization's runs, and delete **draft** runs only. Approved, posted and cancelled runs are frozen.
4. Row-level security by membership; the app role is `authenticated`.

## Rules
Synthetic data only. No secrets. One solution file.

## How we judge
Hidden checks cover every legal and illegal move, self-approval (including by an admin), roles, uniqueness with cancellation, direct updates, frozen runs, and other organizations.
