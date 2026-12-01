create function a09.ar_aging(p_org uuid, p_as_of date)
returns table (customer_id uuid, customer_name text, current_amt numeric, d1_30 numeric, d31_60 numeric, d61_90 numeric, d90_plus numeric, total_outstanding numeric)
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null or not exists (select 1 from a09.membership m where m.organization_id = p_org and m.user_id = auth.uid()) then raise exception 'NOT_A_MEMBER'; end if;
  return query
  with o as (
    select i.customer_id, (p_as_of - i.due_date) as dpd,
           i.total - coalesce((select sum(a.amount) from a09.receipt_allocation a where a.invoice_id = i.id and a.allocated_on <= p_as_of), 0) as outstanding
      from a09.invoice i where i.organization_id = p_org and i.status = 'issued')
  select c.id, c.name,
         coalesce(sum(o.outstanding) filter (where o.dpd <= 0), 0), coalesce(sum(o.outstanding) filter (where o.dpd between 1 and 30), 0),
         coalesce(sum(o.outstanding) filter (where o.dpd between 31 and 60), 0), coalesce(sum(o.outstanding) filter (where o.dpd between 61 and 90), 0),
         coalesce(sum(o.outstanding) filter (where o.dpd > 90), 0), sum(o.outstanding)
    from o join a09.customer c on c.id = o.customer_id and c.organization_id = p_org
   where o.outstanding > 0 group by c.id, c.name order by c.name;
end $$;
create table a09.payment_proposal (id uuid primary key default gen_random_uuid(), organization_id uuid not null references a09.organization, invoice_id uuid not null references a09.invoice,
  amount numeric(14,2) not null check (amount > 0), status text not null default 'proposed' check (status in ('proposed','approved','rejected')), created_by uuid default auth.uid(), created_at timestamptz not null default now());
alter table a09.payment_proposal enable row level security;
create policy pp_r on a09.payment_proposal for select to authenticated using (exists (select 1 from a09.membership m where m.organization_id = payment_proposal.organization_id and m.user_id = auth.uid()));
grant select on a09.payment_proposal to authenticated;
create function a09.propose_payment(p_invoice uuid, p_amount numeric) returns uuid language plpgsql security definer set search_path = '' as $$
declare i a09.invoice; outstanding numeric; pid uuid;
begin
  select * into i from a09.invoice where id = p_invoice;
  if not found or auth.uid() is null or not exists (select 1 from a09.membership m where m.organization_id = i.organization_id and m.user_id = auth.uid()) then raise exception 'NOT_FOUND'; end if;
  if i.status <> 'issued' then raise exception 'NOT_ISSUED'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'BAD_AMOUNT'; end if;
  select i.total - coalesce(sum(a.amount), 0) into outstanding from a09.receipt_allocation a where a.invoice_id = i.id and a.allocated_on <= current_date;
  if p_amount > outstanding then raise exception 'EXCEEDS_OUTSTANDING'; end if;
  insert into a09.payment_proposal (organization_id, invoice_id, amount) values (i.organization_id, i.id, p_amount) returning id into pid;
  return pid;
end $$;
revoke all on function a09.ar_aging(uuid,date), a09.propose_payment(uuid,numeric) from public;
grant execute on function a09.ar_aging(uuid,date), a09.propose_payment(uuid,numeric) to authenticated;
