create extension if not exists btree_gist;
create table a04.rule_version (
  id uuid primary key default gen_random_uuid(), pack_id uuid not null, organization_id uuid not null,
  effective_from date not null, effective_to date, status text not null default 'draft' check (status in ('draft','approved')),
  parameters jsonb not null, created_by uuid not null default auth.uid(), approved_by uuid, approved_at timestamptz,
  foreign key (pack_id, organization_id) references a04.rule_pack (id, organization_id),
  check (effective_to is null or effective_to >= effective_from),
  check (status = 'draft' or (approved_by is not null and approved_by <> created_by and approved_at is not null)),
  exclude using gist (pack_id with =, daterange(effective_from, coalesce(effective_to, 'infinity'::date), '[]') with &&) where (status = 'approved'));
create function a04.trg_rule_guard() returns trigger language plpgsql as $$
begin
  if tg_op = 'DELETE' then if old.status = 'approved' then raise exception 'APPROVED_IMMUTABLE'; end if; return old; end if;
  if old.status = 'approved' then raise exception 'APPROVED_IMMUTABLE'; end if;
  return new;
end $$;
create trigger rule_guard before update or delete on a04.rule_version for each row execute function a04.trg_rule_guard();
alter table a04.rule_version enable row level security;
create policy rv_all on a04.rule_version for all to authenticated
  using (exists (select 1 from a04.membership m where m.organization_id = rule_version.organization_id and m.user_id = auth.uid()))
  with check (exists (select 1 from a04.membership m where m.organization_id = rule_version.organization_id and m.user_id = auth.uid()));
grant select, delete on a04.rule_version to authenticated;
grant insert (pack_id, organization_id, effective_from, effective_to, parameters) on a04.rule_version to authenticated;
grant update (effective_from, effective_to, parameters) on a04.rule_version to authenticated;
create function a04.approve_rule_version(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare v a04.rule_version;
begin
  select * into v from a04.rule_version where id = p_id for update;
  if not found or not exists (select 1 from a04.role_assignment r where r.organization_id = v.organization_id and r.user_id = auth.uid() and r.role_code = 'RULE_APPROVER')
    then raise exception 'NOT_ALLOWED'; end if;
  if v.status <> 'draft' then raise exception 'NOT_DRAFT'; end if;
  if v.created_by = auth.uid() then raise exception 'MAKER_CHECKER'; end if;
  update a04.rule_version set status = 'approved', approved_by = auth.uid(), approved_at = now() where id = p_id;
end $$;
create function a04.resolve_rule(p_pack uuid, p_on date) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare v a04.rule_version;
begin
  if not exists (select 1 from a04.rule_pack p join a04.membership m on m.organization_id = p.organization_id and m.user_id = auth.uid() where p.id = p_pack) then raise exception 'NOT_FOUND'; end if;
  select * into v from a04.rule_version where pack_id = p_pack and status = 'approved' and effective_from <= p_on and (effective_to is null or effective_to >= p_on);
  if not found then raise exception 'RULE_MISSING: no approved rule for pack % on %', p_pack, p_on; end if;
  return jsonb_build_object('version_id', v.id, 'parameters', v.parameters);
end $$;
revoke all on function a04.approve_rule_version(uuid), a04.resolve_rule(uuid,date) from public;
grant execute on function a04.approve_rule_version(uuid), a04.resolve_rule(uuid,date) to authenticated;
