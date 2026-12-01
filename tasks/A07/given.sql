-- GIVEN (do not edit). Synthetic. Recruitment (Scout).
create schema a07; grant usage on schema a07 to authenticated;
create table a07.organization (id uuid primary key);
create table a07.membership (organization_id uuid not null references a07.organization, user_id uuid not null, primary key (organization_id, user_id));
create table a07.role_assignment (organization_id uuid not null references a07.organization, user_id uuid not null, role_code text not null, primary key (organization_id, user_id, role_code));
create table a07.job (id uuid primary key, organization_id uuid not null references a07.organization, title text not null, unique (id, organization_id));
create table a07.candidate (id uuid primary key, organization_id uuid not null references a07.organization, full_name text not null, email text not null, phone text, unique (id, organization_id));
grant select on a07.membership, a07.role_assignment to authenticated;
