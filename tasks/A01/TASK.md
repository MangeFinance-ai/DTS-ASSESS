# A01 — Who may do what? (Platform access control)

**Time box:** 75 minutes · **Services practised:** platform, gateway (authorization step) · **Skills:** RLS, SECURITY DEFINER, session identity

## Situation
Every Druthion service asks one question before it does anything: *may this signed-in user perform this privilege on this interface in this organization?* You build that answer in the database, and prove one table obeys it.

## You are given
`tasks/A01/given.sql`: organizations, memberships, roles, interfaces, role assignments and grants. Do not change it.
In this practice database the signed-in user is `auth.uid()`. Nothing else tells you who the user is.

## You build (one file: `solution/A01.sql`)
1. `a01.can(p_org uuid, p_interface text, p_privilege text) returns boolean`
   - The user comes from `auth.uid()`, never from an argument.
   - True only when the user **is a member** of `p_org` **and** holds a role there whose grants include `p_privilege` on `p_interface`.
   - Roles are **additive**: privileges from several roles add up.
   - `FULL_ACCESS` means READ, CREATE, UPDATE and DELETE. It does **not** include APPROVE.
   - Anything unknown, null, or not signed in returns `false`. It never raises for bad input.
   - It must not be callable by `anon`, and it must be safe as `SECURITY DEFINER` (fixed `search_path`).
2. Table `a01.project (id uuid pk default gen_random_uuid(), organization_id uuid not null → organization, name text not null)` with row-level security:
   - SELECT needs READ, INSERT needs CREATE, UPDATE needs UPDATE, DELETE needs DELETE, all on interface `'PROJECT'`, for the row's organization.
   - The app role is `authenticated`. Grant it only what it needs.

## Rules
Synthetic data only. No secrets. Nothing outside your solution file. Explain your choices when we review; you may use an AI assistant, but you must be able to defend every line.

## How we judge
Your file is applied to a clean database and run against checks you cannot see: the cases above plus cross-organization access, additive roles, wrong role, no session, and attempts to cheat the function. `bash scripts/run_visible.sh A01` runs the checks you can see (object names).
