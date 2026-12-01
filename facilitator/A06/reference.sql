create table a06.timesheet (
  id uuid primary key default gen_random_uuid(), organization_id uuid not null, employee_id uuid not null,
  week_start date not null check (extract(isodow from week_start) = 1), hours numeric(5,2) not null check (hours >= 0 and hours <= 168),
  status text not null default 'draft' check (status in ('draft','submitted','approved','rejected')), decided_by uuid, decided_at timestamptz,
  unique (employee_id, week_start), foreign key (employee_id, organization_id) references a06.employee (id, organization_id));
create table a06.outbox (id uuid primary key default gen_random_uuid(), organization_id uuid not null, event_type text not null, payload jsonb not null,
  idempotency_key text not null, created_at timestamptz not null default now(), unique (organization_id, idempotency_key));
alter table a06.timesheet enable row level security; alter table a06.outbox enable row level security;
create function a06.is_owner(p_emp uuid) returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from a06.employee e where e.id = p_emp and e.user_id = auth.uid()) $$;
create function a06.can_see(p_emp uuid) returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from a06.employee e where e.id = p_emp and (e.user_id = auth.uid()
      or exists (select 1 from a06.employee mgr where mgr.id = e.manager_employee_id and mgr.user_id = auth.uid())
      or exists (select 1 from a06.role_assignment r where r.organization_id = e.organization_id and r.user_id = auth.uid() and r.role_code = 'HR'))) $$;
create policy ts_r on a06.timesheet for select to authenticated using (a06.can_see(employee_id));
create policy ts_c on a06.timesheet for insert to authenticated with check (a06.is_owner(employee_id) and status = 'draft');
create policy ts_u on a06.timesheet for update to authenticated using (a06.is_owner(employee_id) and status = 'draft') with check (a06.is_owner(employee_id) and status = 'draft');
grant select on a06.timesheet to authenticated;
grant insert (organization_id, employee_id, week_start, hours) on a06.timesheet to authenticated;
grant update (hours) on a06.timesheet to authenticated;
create function a06.trg_ts_guard() returns trigger language plpgsql as $$
begin
  if tg_op = 'DELETE' then raise exception 'TIMESHEET_NO_DELETE'; end if;
  if old.status = 'approved' then raise exception 'TIMESHEET_FINAL'; end if;
  return new;
end $$;
create trigger ts_guard before update or delete on a06.timesheet for each row execute function a06.trg_ts_guard();
create function a06.submit_timesheet(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare t a06.timesheet;
begin
  select * into t from a06.timesheet where id = p_id for update;
  if not found or not a06.is_owner(t.employee_id) then raise exception 'NOT_FOUND'; end if;
  if t.status <> 'draft' then raise exception 'NOT_DRAFT'; end if;
  update a06.timesheet set status = 'submitted' where id = p_id;
end $$;
create function a06.approve_timesheet(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare t a06.timesheet; e a06.employee; ok boolean;
begin
  select * into t from a06.timesheet where id = p_id for update;
  if not found then raise exception 'NOT_FOUND'; end if;
  select * into e from a06.employee where id = t.employee_id;
  if e.user_id = auth.uid() then raise exception 'SELF_APPROVAL'; end if;
  ok := exists (select 1 from a06.employee m where m.id = e.manager_employee_id and m.user_id = auth.uid())
     or exists (select 1 from a06.role_assignment r where r.organization_id = e.organization_id and r.user_id = auth.uid() and r.role_code = 'HR');
  if not ok then raise exception 'NOT_ALLOWED'; end if;
  if t.status <> 'submitted' then raise exception 'NOT_SUBMITTED'; end if;
  update a06.timesheet set status = 'approved', decided_by = auth.uid(), decided_at = now() where id = p_id;
  insert into a06.outbox (organization_id, event_type, payload, idempotency_key)
  values (t.organization_id, 'TimesheetApproved.v1', jsonb_build_object('timesheet_id', t.id, 'employee_id', t.employee_id, 'week_start', t.week_start, 'hours', t.hours), 'timesheet:' || t.id || ':approved')
  on conflict (organization_id, idempotency_key) do nothing;
end $$;
revoke all on function a06.is_owner(uuid), a06.can_see(uuid), a06.submit_timesheet(uuid), a06.approve_timesheet(uuid) from public;
grant execute on function a06.is_owner(uuid), a06.can_see(uuid), a06.submit_timesheet(uuid), a06.approve_timesheet(uuid) to authenticated;
