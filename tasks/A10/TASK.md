# A10 — An AI feature that cannot overspend or hide what it did (AI)

**Time box:** 75 minutes · **Services practised:** ai, automation (idempotent recording) · **Skills:** quotas, audit without content, session identity

## Situation
Every AI call is metered against the organization's monthly budget and every action is audited. The audit log stores **hashes and tool names, never the content** of prompts or documents.

## You are given
`tasks/A10/given.sql`: organizations, memberships, and a monthly budget per organization in micros (1,000,000 micros = 1 currency unit). Do not change it.

## You build (`solution/A10.sql`)
1. `a10.ai_usage`: `id`, `organization_id`, `user_id` (from the session), `agent text`, `tokens_in int`, `tokens_out int` (both ≥ 0), `cost_micros bigint` (≥ 0), `created_at`.
2. `a10.ai_check_and_record(p_org uuid, p_agent text, p_tokens_in int, p_tokens_out int, p_cost_micros bigint) returns bigint`
   - The caller must be a member of `p_org`; the organization must have a budget (otherwise error `NO_BUDGET`).
   - Sums this **calendar month's** (UTC) usage of the organization. If that plus the new cost would exceed the limit, raise `BUDGET_EXCEEDED` and record **nothing**. Exactly reaching the limit is allowed.
   - Otherwise record the usage and return the **remaining** budget in micros.
   - Two calls at once must not be able to overspend together.
3. `a10.ai_action_log`: `id`, `organization_id`, `user_id` (from the session), `event text`, `agent text`, `tool_names text[]`, `content_sha256 text` (null, or 64 lowercase hex), `created_at`. **No column may hold prompt, message or document text.** Append-only: never updated or deleted, by anyone.
4. `a10.log_ai_action(p_org uuid, p_event text, p_agent text, p_tools text[], p_content_sha256 text) returns uuid`: member only; the user is taken from the session and cannot be passed in.
5. App users read only their own organization's usage and log rows; they write only through the two functions. The app role is `authenticated`.

## Rules
Synthetic data only. No secrets. One solution file.

## How we judge
Hidden checks cover limits (exact, over, month boundary), nothing recorded on failure, access, the log's shape and immutability, and who the log says did it.
