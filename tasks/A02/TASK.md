# A02 — Invoices that cannot be changed after they are issued (Books, AR)

**Time box:** 90 minutes · **Services practised:** books · **Skills:** multi-tenant tables, US/India entities, numbering, immutability

## Situation
Books issues invoices for legal entities in the US and in India. An issued invoice is a financial record: nobody edits it, nobody deletes it. It can only be voided.

## You are given
`tasks/A02/given.sql`: organizations, memberships, legal entities (country + currency) and customers. Do not change it.

## You build (`solution/A02.sql`)
1. `a02.invoice` with: `id` (uuid pk, default `gen_random_uuid()`), `organization_id`, `legal_entity_id`, `customer_id`, `country_code`, `currency`, `number` (null until issued), `status` (`draft` | `issued` | `void`, default `draft`), `total numeric(14,2)` (default 0).
   - The entity and the customer must belong to the invoice's organization; `country_code` and `currency` must equal the entity's.
2. `a02.invoice_line`: `id`, `invoice_id`, `description`, `quantity numeric(12,3) > 0`, `unit_price numeric(14,2) >= 0`, and `line_total` = quantity × unit_price rounded to 2 decimals, **calculated by the database**.
3. `a02.issue_invoice(p_invoice_id uuid) returns text`
   - Needs at least one line. Sets `total` to the sum of the line totals, sets status `issued`, and assigns the number: country code + `-` + a 6-digit counter **per legal entity**, with no gaps (`US-000001`, `US-000002`; the India entity counts separately: `IN-000001`). A failed attempt must not use up a number.
   - Raises an error if the invoice is not a draft.
4. `a02.void_invoice(p_invoice_id uuid)`: only issued → void. The row stays.
5. After issue: header and lines can no longer be changed or deleted. Drafts may be edited and deleted. A normal user must not be able to set `status`, `number` or `total` directly; only the two functions change them.
6. Row-level security by organization membership. The app role is `authenticated`; grant only what it needs.

## Rules
Synthetic data only. No secrets. One solution file.

## How we judge
Hidden checks cover: totals and rounding, numbering per entity without gaps, immutability, void, mismatched customer/entity/country, another organization's data, and direct attempts to bypass the functions.
