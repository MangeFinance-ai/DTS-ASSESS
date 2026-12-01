-- GIVEN (do not edit). Synthetic. Receivables for reporting and banking.
create schema a09; grant usage on schema a09 to authenticated;
create table a09.organization (id uuid primary key);
create table a09.membership (organization_id uuid not null references a09.organization, user_id uuid not null, primary key (organization_id, user_id));
create table a09.customer (id uuid primary key, organization_id uuid not null references a09.organization, name text not null);
create table a09.invoice (id uuid primary key, organization_id uuid not null references a09.organization, customer_id uuid not null references a09.customer,
  number text not null, due_date date not null, total numeric(14,2) not null, status text not null check (status in ('issued','void')));
create table a09.receipt_allocation (id uuid primary key default gen_random_uuid(), invoice_id uuid not null references a09.invoice, amount numeric(14,2) not null check (amount > 0), allocated_on date not null);
grant select on a09.membership to authenticated;
