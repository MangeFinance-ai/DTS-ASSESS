-- GIVEN (do not edit). Synthetic. Two legal entities (US and India) per organization.
create schema a02; grant usage on schema a02 to authenticated;
create table a02.organization (id uuid primary key);
create table a02.membership (organization_id uuid not null references a02.organization, user_id uuid not null, primary key (organization_id, user_id));
create table a02.legal_entity (id uuid primary key, organization_id uuid not null references a02.organization, country_code text not null check (country_code in ('US','IN')),
  currency text not null, unique (id, organization_id));
create table a02.customer (id uuid primary key, organization_id uuid not null references a02.organization, name text not null, unique (id, organization_id));
grant select on a02.membership, a02.legal_entity, a02.customer to authenticated;
