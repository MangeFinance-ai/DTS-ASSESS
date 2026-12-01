# A03 — The only way to write the books (Ledger)

**Time box:** 90 minutes · **Services practised:** ledger · **Skills:** double entry, idempotency, immutability, reversal

## Situation
Ledger is the only service allowed to write journals. Other services call it. A posted journal is never edited or deleted: mistakes are fixed by a reversal.

## You are given
`tasks/A03/given.sql`: organizations, memberships, accounts and accounting periods (open/closed). Do not change it.

## You build (`solution/A03.sql`)
1. `a03.journal`: `id`, `organization_id`, `period_id`, `idempotency_key text not null`, `reversal_of uuid null` (→ journal), timestamps. The same key can be used only once per organization.
2. `a03.journal_line`: `id`, `journal_id`, `account_id`, `debit numeric(14,2)`, `credit numeric(14,2)`. Each line has **either** a debit **or** a credit, greater than zero, never negative, never both.
3. `a03.post_journal(p_org uuid, p_period uuid, p_key text, p_lines jsonb) returns uuid`
   - `p_lines` looks like `[{"account_id":"…","debit":100},{"account_id":"…","credit":100}]`.
   - The caller must be a member of `p_org`. The period must belong to `p_org` and be **open**. Every account must belong to `p_org`.
   - At least two lines. Total debits must equal total credits.
   - **Idempotent:** calling again with the same key returns the same journal id and writes nothing new.
4. `a03.reverse_journal(p_journal_id uuid, p_period uuid, p_key text) returns uuid`: posts a new journal with every debit and credit swapped, `reversal_of` set. A journal can be reversed **once**. The same key returns the same reversal. The period must be open.
5. Posted journals and their lines can **never** be updated or deleted by anyone. App users cannot write the tables directly; they can read their own organization's journals (RLS by membership). They use the two functions.

## Rules
Synthetic data only. No secrets. One solution file.

## How we judge
Hidden checks cover balance, closed periods, wrong-organization accounts and periods, idempotency, immutability (even for a superuser session), reversal rules, and direct writes.
