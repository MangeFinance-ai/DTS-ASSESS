create function a01.can(p_org uuid, p_interface text, p_privilege text) returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce((
    select true
     where p_org is not null and p_interface is not null and p_privilege is not null and auth.uid() is not null
       and exists (select 1 from a01.membership m where m.organization_id = p_org and m.user_id = auth.uid())
       and exists (select 1 from a01.role_assignment ra join a01.role_interface_grant g on g.role_code = ra.role_code
                    where ra.organization_id = p_org and ra.user_id = auth.uid() and g.interface_code = p_interface
                      and (g.privilege = p_privilege or (g.privilege = 'FULL_ACCESS' and p_privilege in ('READ','CREATE','UPDATE','DELETE'))))
  ), false)
$$;
revoke all on function a01.can(uuid,text,text) from public;
grant execute on function a01.can(uuid,text,text) to authenticated;

create table a01.project (id uuid primary key default gen_random_uuid(), organization_id uuid not null references a01.organization, name text not null);
alter table a01.project enable row level security;
create policy project_r on a01.project for select to authenticated using (a01.can(organization_id, 'PROJECT', 'READ'));
create policy project_c on a01.project for insert to authenticated with check (a01.can(organization_id, 'PROJECT', 'CREATE'));
create policy project_u on a01.project for update to authenticated using (a01.can(organization_id, 'PROJECT', 'UPDATE')) with check (a01.can(organization_id, 'PROJECT', 'UPDATE'));
create policy project_d on a01.project for delete to authenticated using (a01.can(organization_id, 'PROJECT', 'DELETE'));
grant select, insert, update, delete on a01.project to authenticated;
