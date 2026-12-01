-- GIVEN (do not edit). Synthetic. Platform access model, simplified.
create schema a01; grant usage on schema a01 to authenticated;
create table a01.organization (id uuid primary key, name text not null);
create table a01.membership (organization_id uuid not null references a01.organization, user_id uuid not null, primary key (organization_id, user_id));
create table a01.role (code text primary key);
create table a01.interface (code text primary key);
create table a01.role_assignment (id uuid primary key default gen_random_uuid(), organization_id uuid not null references a01.organization, user_id uuid not null, role_code text not null references a01.role, unique (organization_id, user_id, role_code));
create table a01.role_interface_grant (role_code text not null references a01.role, interface_code text not null references a01.interface,
  privilege text not null check (privilege in ('READ','CREATE','UPDATE','DELETE','APPROVE','FULL_ACCESS')), primary key (role_code, interface_code, privilege));
