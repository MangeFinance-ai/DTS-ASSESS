alter table a07.candidate enable row level security;
create policy cand_r on a07.candidate for select to authenticated using (exists (select 1 from a07.role_assignment r where r.organization_id = candidate.organization_id and r.user_id = auth.uid() and r.role_code = 'RECRUITER'));
grant select on a07.candidate to authenticated;
create view a07.candidate_directory as
  select c.id,
         (select string_agg(upper(left(p,1)) || '.', ' ') from unnest(string_to_array(trim(c.full_name), ' ')) p where p <> '') as display_name,
         left(c.email,1) || '***@' || split_part(c.email,'@',2) as masked_email
    from a07.candidate c
   where exists (select 1 from a07.membership m where m.organization_id = c.organization_id and m.user_id = auth.uid());
grant select on a07.candidate_directory to authenticated;
create table a07.application (
  id uuid primary key default gen_random_uuid(), organization_id uuid not null references a07.organization, candidate_id uuid not null, job_id uuid not null,
  stage text not null default 'applied' check (stage in ('applied','screen','interview','offer','hired','rejected')), unique (candidate_id, job_id),
  foreign key (candidate_id, organization_id) references a07.candidate (id, organization_id), foreign key (job_id, organization_id) references a07.job (id, organization_id));
create table a07.stage_history (id uuid primary key default gen_random_uuid(), application_id uuid not null references a07.application, from_stage text, to_stage text not null,
  changed_by uuid default auth.uid(), changed_at timestamptz not null default now());
create function a07.trg_history_immutable() returns trigger language plpgsql as $$ begin raise exception 'HISTORY_APPEND_ONLY'; end $$;
create trigger history_immutable before update or delete on a07.stage_history for each row execute function a07.trg_history_immutable();
alter table a07.application enable row level security; alter table a07.stage_history enable row level security;
create policy app_r on a07.application for select to authenticated using (exists (select 1 from a07.role_assignment r where r.organization_id = application.organization_id and r.user_id = auth.uid() and r.role_code = 'RECRUITER'));
create policy hist_r on a07.stage_history for select to authenticated using (exists (select 1 from a07.application a join a07.role_assignment r on r.organization_id = a.organization_id and r.user_id = auth.uid() and r.role_code = 'RECRUITER' where a.id = stage_history.application_id));
grant select on a07.application, a07.stage_history to authenticated;
create function a07.move_stage(p_application uuid, p_to text) returns void language plpgsql security definer set search_path = '' as $$
declare a a07.application; ok boolean;
begin
  select * into a from a07.application where id = p_application for update;
  if not found or not exists (select 1 from a07.role_assignment r where r.organization_id = a.organization_id and r.user_id = auth.uid() and r.role_code = 'RECRUITER') then raise exception 'NOT_FOUND'; end if;
  ok := (a.stage, p_to) in (('applied','screen'),('screen','interview'),('interview','offer'),('offer','hired'),('applied','rejected'),('screen','rejected'),('interview','rejected'),('offer','rejected'));
  if not ok then raise exception 'ILLEGAL_TRANSITION % -> %', a.stage, p_to; end if;
  update a07.application set stage = p_to where id = a.id;
  insert into a07.stage_history (application_id, from_stage, to_stage) values (a.id, a.stage, p_to);
end $$;
revoke all on function a07.move_stage(uuid,text) from public; grant execute on function a07.move_stage(uuid,text) to authenticated;
