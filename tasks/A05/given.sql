-- GIVEN (do not edit). Synthetic.
create schema a05; grant usage on schema a05 to authenticated;
create table a05.organization (id uuid primary key);
create table a05.membership (organization_id uuid not null references a05.organization, user_id uuid not null, primary key (organization_id, user_id));
create table a05.role_assignment (organization_id uuid not null references a05.organization, user_id uuid not null, role_code text not null, primary key (organization_id, user_id, role_code));
create table a05.legal_entity (id uuid primary key, organization_id uuid not null references a05.organization, country_code text not null check (country_code in ('US','IN')), unique (id, organization_id));
grant select on a05.membership, a05.role_assignment, a05.legal_entity to authenticated;
