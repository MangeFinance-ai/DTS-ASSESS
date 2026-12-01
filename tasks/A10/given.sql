-- GIVEN (do not edit). Synthetic. AI governance: budgets and audit.
create schema a10; grant usage on schema a10 to authenticated;
create table a10.organization (id uuid primary key);
create table a10.membership (organization_id uuid not null references a10.organization, user_id uuid not null, primary key (organization_id, user_id));
create table a10.ai_budget (organization_id uuid primary key references a10.organization, monthly_limit_micros bigint not null check (monthly_limit_micros >= 0));
grant select on a10.membership to authenticated;
