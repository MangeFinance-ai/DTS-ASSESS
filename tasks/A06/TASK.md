# A06 — Approved time is the only thing payroll trusts (People, timesheets)

**Time box:** 90 minutes · **Services practised:** people, automation (event outbox) · **Skills:** ownership rules, approval, events exactly once

## Situation
Only **approved** time flows to payroll and billing. Approval publishes an event, `TimesheetApproved.v1`, through a database outbox so other services can react. Approving twice must never publish twice.

## You are given
`tasks/A06/given.sql`: organizations, memberships, role assignments and employees (with a manager). The role `HR` exists. Do not change it.

## You build (`solution/A06.sql`)
1. `a06.timesheet`: `id`, `organization_id`, `employee_id` (must belong to the organization), `week_start date` (must be a **Monday**), `hours numeric(5,2)` (0 to 168), `status` (`draft` | `submitted` | `approved` | `rejected`, default `draft`), `decided_by`, `decided_at`. One timesheet per employee per week.
2. Visibility: an employee sees their own timesheets; a manager sees their direct reports'; `HR` sees the whole organization; nobody else sees anything.
3. An employee can create and edit **only their own, only while `draft`**. Nobody can write `status`, `decided_by` or `decided_at` directly.
4. `a06.submit_timesheet(p_id uuid)`: only the owner, `draft → submitted`.
5. `a06.approve_timesheet(p_id uuid)`: `submitted → approved`; allowed for the employee's **manager** or `HR`, and **never for the employee themselves**, even if they are HR. Records who and when.
6. `a06.outbox`: `id`, `organization_id`, `event_type`, `payload jsonb`, `idempotency_key`, `created_at`; the key is unique per organization. Approval writes one row: `event_type = 'TimesheetApproved.v1'`, payload with `timesheet_id`, `employee_id`, `week_start`, `hours`, key `timesheet:<id>:approved`. Approved timesheets are final. App users cannot read or write the outbox.

## Rules
Synthetic data only. No secrets. One solution file.

## How we judge
Hidden checks cover who can see/edit/submit/approve, self-approval, the event payload and exactly-once behaviour, editing after submit, and other organizations.
