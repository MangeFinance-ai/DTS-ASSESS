create table a02.invoice_counter (legal_entity_id uuid primary key references a02.legal_entity(id), last_number int not null default 0);
create table a02.invoice (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references a02.organization,
  legal_entity_id uuid not null, customer_id uuid not null,
  country_code text not null check (country_code in ('US','IN')), currency text not null,
  number text, status text not null default 'draft' check (status in ('draft','issued','void')),
  total numeric(14,2) not null default 0,
  unique (legal_entity_id, number),
  foreign key (legal_entity_id, organization_id) references a02.legal_entity (id, organization_id),
  foreign key (customer_id, organization_id) references a02.customer (id, organization_id));
create table a02.invoice_line (
  id uuid primary key default gen_random_uuid(), invoice_id uuid not null references a02.invoice on delete cascade,
  description text not null, quantity numeric(12,3) not null check (quantity > 0), unit_price numeric(14,2) not null check (unit_price >= 0),
  line_total numeric(14,2) generated always as (round(quantity * unit_price, 2)) stored);

create function a02.trg_invoice_guard() returns trigger language plpgsql as $$
begin
  if tg_op = 'DELETE' then if old.status <> 'draft' then raise exception 'INVOICE_IMMUTABLE'; end if; return old; end if;
  if not exists (select 1 from a02.legal_entity e where e.id = new.legal_entity_id and e.organization_id = new.organization_id and e.country_code = new.country_code and e.currency = new.currency)
    then raise exception 'ENTITY_MISMATCH'; end if;
  if tg_op = 'UPDATE' and old.status <> 'draft' then
    if not (old.status = 'issued' and new.status = 'void'
            and (new.id,new.organization_id,new.legal_entity_id,new.customer_id,new.country_code,new.currency,new.number,new.total)
                is not distinct from (old.id,old.organization_id,old.legal_entity_id,old.customer_id,old.country_code,old.currency,old.number,old.total))
    then raise exception 'INVOICE_IMMUTABLE'; end if;
  end if;
  return new;
end $$;
create trigger invoice_guard before insert or update or delete on a02.invoice for each row execute function a02.trg_invoice_guard();

create function a02.trg_line_guard() returns trigger language plpgsql as $$
declare s text;
begin
  select status into s from a02.invoice where id = case when tg_op = 'DELETE' then old.invoice_id else new.invoice_id end;
  if s is not null and s <> 'draft' then raise exception 'INVOICE_IMMUTABLE'; end if;
  if tg_op = 'DELETE' then return old; end if; return new;
end $$;
create trigger line_guard before insert or update or delete on a02.invoice_line for each row execute function a02.trg_line_guard();

alter table a02.invoice enable row level security; alter table a02.invoice_line enable row level security;
create policy inv_all on a02.invoice for all to authenticated
  using (exists (select 1 from a02.membership m where m.organization_id = invoice.organization_id and m.user_id = auth.uid()))
  with check (exists (select 1 from a02.membership m where m.organization_id = invoice.organization_id and m.user_id = auth.uid()));
create policy line_all on a02.invoice_line for all to authenticated
  using (exists (select 1 from a02.invoice i where i.id = invoice_line.invoice_id))
  with check (exists (select 1 from a02.invoice i where i.id = invoice_line.invoice_id));
grant select, delete on a02.invoice to authenticated;
grant insert (organization_id, legal_entity_id, customer_id, country_code, currency) on a02.invoice to authenticated;
grant update (customer_id) on a02.invoice to authenticated;
grant select, insert, update, delete on a02.invoice_line to authenticated;

create function a02.issue_invoice(p_invoice_id uuid) returns text language plpgsql security definer set search_path = '' as $$
declare v a02.invoice; n int; tot numeric; cnt int; num text;
begin
  select * into v from a02.invoice where id = p_invoice_id for update;
  if not found or not exists (select 1 from a02.membership m where m.organization_id = v.organization_id and m.user_id = auth.uid()) then raise exception 'NOT_FOUND'; end if;
  if v.status <> 'draft' then raise exception 'NOT_DRAFT'; end if;
  select coalesce(sum(line_total), 0), count(*) into tot, cnt from a02.invoice_line where invoice_id = v.id;
  if cnt = 0 then raise exception 'NO_LINES'; end if;
  insert into a02.invoice_counter (legal_entity_id, last_number) values (v.legal_entity_id, 1)
    on conflict (legal_entity_id) do update set last_number = a02.invoice_counter.last_number + 1 returning last_number into n;
  num := v.country_code || '-' || lpad(n::text, 6, '0');
  update a02.invoice set status = 'issued', number = num, total = tot where id = v.id;
  return num;
end $$;
create function a02.void_invoice(p_invoice_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare v a02.invoice;
begin
  select * into v from a02.invoice where id = p_invoice_id for update;
  if not found or not exists (select 1 from a02.membership m where m.organization_id = v.organization_id and m.user_id = auth.uid()) then raise exception 'NOT_FOUND'; end if;
  if v.status <> 'issued' then raise exception 'NOT_ISSUED'; end if;
  update a02.invoice set status = 'void' where id = v.id;
end $$;
revoke all on function a02.issue_invoice(uuid), a02.void_invoice(uuid) from public;
grant execute on function a02.issue_invoice(uuid), a02.void_invoice(uuid) to authenticated;
