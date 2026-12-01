create table a08.employee_document (
  id uuid primary key default gen_random_uuid(), organization_id uuid not null, employee_id uuid not null, doc_type text not null, version int not null check (version >= 1),
  storage_path text not null, sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'), status text not null default 'published' check (status in ('published','withdrawn')),
  created_by uuid default auth.uid(), created_at timestamptz not null default now(),
  unique (employee_id, doc_type, version), foreign key (employee_id, organization_id) references a08.employee (id, organization_id));
alter table a08.employee_document enable row level security;
create policy doc_self on a08.employee_document for select to authenticated using (status = 'published' and exists (select 1 from a08.employee e where e.id = employee_document.employee_id and e.user_id = auth.uid()));
create policy doc_hr on a08.employee_document for select to authenticated using (exists (select 1 from a08.role_assignment r where r.organization_id = employee_document.organization_id and r.user_id = auth.uid() and r.role_code = 'HR'));
grant select on a08.employee_document to authenticated;
create function a08.trg_doc_guard() returns trigger language plpgsql as $$
begin
  if tg_op = 'DELETE' then raise exception 'DOCUMENT_NO_DELETE'; end if;
  if not (old.status = 'published' and new.status = 'withdrawn'
     and (new.id,new.organization_id,new.employee_id,new.doc_type,new.version,new.storage_path,new.sha256,new.created_by,new.created_at) is not distinct from (old.id,old.organization_id,old.employee_id,old.doc_type,old.version,old.storage_path,old.sha256,old.created_by,old.created_at))
  then raise exception 'DOCUMENT_IMMUTABLE'; end if;
  return new;
end $$;
create trigger doc_guard before update or delete on a08.employee_document for each row execute function a08.trg_doc_guard();
create function a08.publish_document(p_employee uuid, p_doc_type text, p_path text, p_sha256 text) returns int language plpgsql security definer set search_path = '' as $$
declare e a08.employee; last_v int; last_sha text; v int;
begin
  select * into e from a08.employee where id = p_employee;
  if not found or not exists (select 1 from a08.role_assignment r where r.organization_id = e.organization_id and r.user_id = auth.uid() and r.role_code = 'HR') then raise exception 'NOT_ALLOWED'; end if;
  if p_path is null or left(p_path,1) = '/' or position('..' in p_path) > 0 or position(E'\\' in p_path) > 0 or left(p_path, length(e.organization_id::text) + 1) <> e.organization_id::text || '/' then raise exception 'BAD_PATH'; end if;
  if p_sha256 is null or p_sha256 !~ '^[0-9a-f]{64}$' then raise exception 'BAD_CHECKSUM'; end if;
  perform 1 from a08.employee where id = p_employee for update;
  select version, sha256 into last_v, last_sha from a08.employee_document where employee_id = p_employee and doc_type = p_doc_type order by version desc limit 1;
  if found and last_sha = p_sha256 then return last_v; end if;
  v := coalesce(last_v, 0) + 1;
  insert into a08.employee_document (organization_id, employee_id, doc_type, version, storage_path, sha256) values (e.organization_id, p_employee, p_doc_type, v, p_path, p_sha256);
  return v;
end $$;
create function a08.withdraw_document(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare d a08.employee_document;
begin
  select * into d from a08.employee_document where id = p_id for update;
  if not found or not exists (select 1 from a08.role_assignment r where r.organization_id = d.organization_id and r.user_id = auth.uid() and r.role_code = 'HR') then raise exception 'NOT_ALLOWED'; end if;
  if d.status <> 'published' then raise exception 'NOT_PUBLISHED'; end if;
  update a08.employee_document set status = 'withdrawn' where id = p_id;
end $$;
revoke all on function a08.publish_document(uuid,text,text,text), a08.withdraw_document(uuid) from public;
grant execute on function a08.publish_document(uuid,text,text,text), a08.withdraw_document(uuid) to authenticated;
