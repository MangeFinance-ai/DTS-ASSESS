-- GIVEN (do not edit). Synthetic.
create schema a03; grant usage on schema a03 to authenticated;
create table a03.organization (id uuid primary key);
create table a03.membership (organization_id uuid not null references a03.organization, user_id uuid not null, primary key (organization_id, user_id));
create table a03.account (id uuid primary key, organization_id uuid not null references a03.organization, code text not null, unique (id, organization_id));
create table a03.accounting_period (id uuid primary key, organization_id uuid not null references a03.organization, status text not null check (status in ('open','closed')), unique (id, organization_id));
grant select on a03.membership, a03.account, a03.accounting_period to authenticated;
