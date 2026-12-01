# A09 — Who owes us, and for how long? (Reporting and Banking)

**Time box:** 75 minutes · **Services practised:** reporting, banking · **Skills:** one definition of "overdue", aggregation, proposals not payments

## Situation
Collections and the reports must agree on what "overdue" means. Banking may *propose* a payment, but nothing in this system ever executes one.

## You are given
`tasks/A09/given.sql`: organizations, memberships, customers, invoices (issued or void) and receipt allocations. Do not change it.

## You build (`solution/A09.sql`)
1. `a09.ar_aging(p_org uuid, p_as_of date)` returns one row per customer with money outstanding, with **exactly** these columns, in this order: `customer_id uuid, customer_name text, current_amt numeric, d1_30 numeric, d31_60 numeric, d61_90 numeric, d90_plus numeric, total_outstanding numeric`.
   - Outstanding for an invoice = `total` minus allocations made **on or before** `p_as_of`. Void invoices never count. Invoices with nothing outstanding never count.
   - Days past due = `p_as_of − due_date`. **0 or less is `current_amt`** (due today is *not* overdue). 1–30 → `d1_30`, 31–60 → `d31_60`, 61–90 → `d61_90`, over 90 → `d90_plus`.
   - For every row the five buckets add up to `total_outstanding`. Rows are ordered by customer name.
   - The caller must be a member of `p_org`; anyone else gets an error, even if they pass a valid organization id. Other organizations' data never appears.
2. `a09.payment_proposal`: `id`, `organization_id`, `invoice_id`, `amount numeric(14,2) > 0`, `status` (`proposed` | `approved` | `rejected` only. There is **no paid or executed status**, by design), `created_by` (from the session).
3. `a09.propose_payment(p_invoice uuid, p_amount numeric) returns uuid`: member of the invoice's organization; invoice must be issued; the amount must be greater than zero and not more than the invoice's current outstanding (as of today). Creates a `proposed` proposal. App users cannot write the table directly and read only their organization's proposals.

## Rules
Synthetic data only. No secrets. One solution file.

## How we judge
Hidden checks cover every bucket boundary (0/1, 30/31, 60/61, 90/91), partial and late allocations, void/paid exclusion, bucket sums, ordering, access, and the proposal rules.
