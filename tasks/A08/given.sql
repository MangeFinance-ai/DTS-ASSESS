-- GIVEN (do not edit). Synthetic. Protected employee documents (payslips, tax forms).
create schema a08; grant usage on schema a08 to authenticated;
create table a08.organization (id uuid primary key);
create table a08.membership (organization_id uuid not null references a08.organization, user_id uuid not null, primary key (organization_id, user_id));
create table a08.role_assignment (organization_id uuid not null references a08.organization, user_id uuid not null, role_code text not null, primary key (organization_id, user_id, role_code));
create table a08.employee (id uuid primary key, organization_id uuid not null references a08.organization, user_id uuid not null, unique (id, organization_id));
grant select on a08.membership, a08.role_assignment, a08.employee to authenticated;
