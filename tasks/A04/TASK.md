# A04 — Payroll rules that change over time (Payroll rule packs, US and India)

**Time box:** 90 minutes · **Services practised:** payroll · **Skills:** effective dating, maker-checker, "missing rule blocks the run"

## Situation
Tax rates and contribution rules are **data**, not code, and they change over time. A new rate must be approved by a second person before it takes effect, and a payroll rerun for an old month must use the rule that applied *then*.

## You are given
`tasks/A04/given.sql`: organizations, memberships, role assignments and rule packs (one per country). Do not change it.

## You build (`solution/A04.sql`)
1. `a04.rule_version`: `id`, `pack_id`, `organization_id`, `effective_from date`, `effective_to date` (null = open-ended, inclusive dates), `status` (`draft` | `approved`, default `draft`), `parameters jsonb`, `created_by` (the signed-in user who created it, set automatically), `approved_by`, `approved_at`.
   - The date range must be valid. **Two approved versions of the same pack must never overlap.**
   - A version is approved only by someone **other than its creator** (enforced in the database).
2. Members of the organization can create and edit **draft** versions. Approved versions can never be changed or deleted.
3. `a04.approve_rule_version(p_id uuid)`: caller needs the role `RULE_APPROVER` in that organization and must not be the creator. Only drafts can be approved. An overlapping approval fails and changes nothing.
4. `a04.resolve_rule(p_pack uuid, p_on date) returns jsonb` returns `{"version_id": "...", "parameters": {...}}` for the approved version covering that date. If there is none (including when only a draft exists) it raises an error containing `RULE_MISSING`: **a missing rule must block calculation, never fall back to a default.** Callers outside the organization get an error.
5. Row-level security by membership; the app role is `authenticated`.

## Rules
Synthetic data only. No secrets. One solution file. (`btree_gist` is available if you want it.)

## How we judge
Hidden checks cover maker-checker, role, overlap, date coverage, "history stays the same after a newer version is approved", immutability, and cross-organization access.
