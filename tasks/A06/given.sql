-- GIVEN (do not edit). Synthetic.
create schema a06; grant usage on schema a06 to authenticated;
create table a06.organization (id uuid primary key);
create table a06.membership (organization_id uuid not null references a06.organization, user_id uuid not null, primary key (organization_id, user_id));
create table a06.role_assignment (organization_id uuid not null references a06.organization, user_id uuid not null, role_code text not null, primary key (organization_id, user_id, role_code));
create table a06.employee (id uuid primary key, organization_id uuid not null references a06.organization, user_id uuid not null, manager_employee_id uuid references a06.employee(id), unique (id, organization_id));
grant select on a06.membership, a06.role_assignment, a06.employee to authenticated;
