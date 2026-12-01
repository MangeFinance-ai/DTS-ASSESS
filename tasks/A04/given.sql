-- GIVEN (do not edit). Synthetic. Payroll rule packs per country.
create schema a04; grant usage on schema a04 to authenticated;
create table a04.organization (id uuid primary key);
create table a04.membership (organization_id uuid not null references a04.organization, user_id uuid not null, primary key (organization_id, user_id));
create table a04.role_assignment (organization_id uuid not null references a04.organization, user_id uuid not null, role_code text not null, primary key (organization_id, user_id, role_code));
create table a04.rule_pack (id uuid primary key, organization_id uuid not null references a04.organization, country_code text not null check (country_code in ('US','IN')), code text not null, unique (id, organization_id));
grant select on a04.membership, a04.role_assignment, a04.rule_pack to authenticated;
