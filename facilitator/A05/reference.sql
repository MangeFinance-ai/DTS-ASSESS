create table a05.payroll_run (
  id uuid primary key default gen_random_uuid(), organization_id uuid not null references a05.organization, legal_entity_id uuid not null,
  period_start date not null, period_end date not null check (period_end > period_start),
  status text not null default 'draft' check (status in ('draft','calculated','approved','posted','cancelled')),
  prepared_by uuid not null default auth.uid(), approved_by uuid, approved_at timestamptz, created_at timestamptz not null default now(),
  foreign key (legal_entity_id, organization_id) references a05.legal_entity (id, organization_id),
  check (status not in ('approved','posted') or (approved_by is not null and approved_by <> prepared_by)));
create unique index payroll_run_one_active on a05.payroll_run (legal_entity_id, period_start) where status <> 'cancelled';
create function a05.trg_run_guard() returns trigger language plpgsql as $$
begin
  if tg_op = 'DELETE' then if old.status <> 'draft' then raise exception 'RUN_FROZEN'; end if; return old; end if;
  if old.status in ('cancelled') then raise exception 'RUN_FROZEN'; end if;
  if old.status in ('approved','posted') and not (new.status = 'posted' and old.status = 'approved'
     and (new.id,new.organization_id,new.legal_entity_id,new.period_start,new.period_end,new.prepared_by,new.approved_by,new.approved_at)
         is not distinct from (old.id,old.organization_id,old.legal_entity_id,old.period_start,old.period_end,old.prepared_by,old.approved_by,old.approved_at))
    then raise exception 'RUN_FROZEN'; end if;
  return new;
end $$;
create trigger run_guard before update or delete on a05.payroll_run for each row execute function a05.trg_run_guard();
alter table a05.payroll_run enable row level security;
create policy run_r on a05.payroll_run for select to authenticated using (exists (select 1 from a05.membership m where m.organization_id = payroll_run.organization_id and m.user_id = auth.uid()));
create policy run_c on a05.payroll_run for insert to authenticated with check (exists (select 1 from a05.membership m where m.organization_id = payroll_run.organization_id and m.user_id = auth.uid()));
create policy run_d on a05.payroll_run for delete to authenticated using (status = 'draft' and exists (select 1 from a05.membership m where m.organization_id = payroll_run.organization_id and m.user_id = auth.uid()));
grant select, delete on a05.payroll_run to authenticated;
grant insert (organization_id, legal_entity_id, period_start, period_end) on a05.payroll_run to authenticated;
create function a05.advance_run(p_run uuid, p_to text) returns void language plpgsql security definer set search_path = '' as $$
declare r a05.payroll_run; admin boolean; prep boolean;
begin
  select * into r from a05.payroll_run where id = p_run for update;
  if not found or not exists (select 1 from a05.membership m where m.organization_id = r.organization_id and m.user_id = auth.uid()) then raise exception 'NOT_FOUND'; end if;
  admin := exists (select 1 from a05.role_assignment x where x.organization_id = r.organization_id and x.user_id = auth.uid() and x.role_code = 'PAYROLL_ADMIN');
  prep := admin or exists (select 1 from a05.role_assignment x where x.organization_id = r.organization_id and x.user_id = auth.uid() and x.role_code = 'PAYROLL_PREPARER');
  if r.status = 'draft' and p_to = 'calculated' and prep then update a05.payroll_run set status = 'calculated' where id = p_run;
  elsif r.status = 'calculated' and p_to = 'draft' and prep then update a05.payroll_run set status = 'draft' where id = p_run;
  elsif r.status in ('draft','calculated') and p_to = 'cancelled' and prep then update a05.payroll_run set status = 'cancelled' where id = p_run;
  elsif r.status = 'calculated' and p_to = 'approved' and admin then
    if r.prepared_by = auth.uid() then raise exception 'MAKER_CHECKER'; end if;
    update a05.payroll_run set status = 'approved', approved_by = auth.uid(), approved_at = now() where id = p_run;
  elsif r.status = 'approved' and p_to = 'posted' and admin then update a05.payroll_run set status = 'posted' where id = p_run;
  else raise exception 'ILLEGAL_TRANSITION % -> %', r.status, p_to; end if;
end $$;
revoke all on function a05.advance_run(uuid,text) from public; grant execute on function a05.advance_run(uuid,text) to authenticated;
