-- users: u1 viewer(A) u2 editor FULL_ACCESS(A) u3 viewer+approver(A) u4 member B FULL_ACCESS u5 role in A but NOT member u6 nobody
insert into a01.organization values ('00000000-0000-4000-8000-0000000000a1','A'),('00000000-0000-4000-8000-0000000000b2','B');
insert into a01.role values ('VIEWER'),('EDITOR'),('APPROVER');
insert into a01.interface values ('PROJECT'),('OTHER');
insert into a01.role_interface_grant values ('VIEWER','PROJECT','READ'),('EDITOR','PROJECT','FULL_ACCESS'),('APPROVER','PROJECT','APPROVE');
insert into a01.membership values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c2'),
  ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c3'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c4');
insert into a01.role_assignment(organization_id,user_id,role_code) values
  ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1','VIEWER'),
  ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c2','EDITOR'),
  ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c3','VIEWER'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c3','APPROVER'),
  ('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c4','EDITOR'),
  ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c5','EDITOR');
insert into a01.project(id,organization_id,name) values ('00000000-0000-4000-8000-000000000e01','00000000-0000-4000-8000-0000000000a1','pA'),('00000000-0000-4000-8000-000000000e02','00000000-0000-4000-8000-0000000000b2','pB');

do $$ begin
 perform t_ok(not has_function_privilege('anon','a01.can(uuid,text,text)','execute'), 'anon must not execute can()');
 perform t_ok((select prosecdef from pg_proc where oid='a01.can(uuid,text,text)'::regprocedure), 'can() must be SECURITY DEFINER');
 perform t_ok((select coalesce(proconfig::text,'') like '%search_path%' from pg_proc where oid='a01.can(uuid,text,text)'::regprocedure), 'can() must fix search_path');
 perform t_ok(not exists (select 1 from pg_proc where oid='a01.can(uuid,text,text)'::regprocedure and pronargs>3), 'no extra args');
end $$;

select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare a uuid := '00000000-0000-4000-8000-0000000000a1'; b uuid := '00000000-0000-4000-8000-0000000000b2'; begin
 perform t_ok(a01.can(a,'PROJECT','READ'), 'viewer reads');
 perform t_ok(not a01.can(a,'PROJECT','CREATE'), 'viewer cannot create');
 perform t_ok(not a01.can(a,'OTHER','READ'), 'grant is per interface');
 perform t_ok(not a01.can(b,'PROJECT','READ'), 'cross-tenant false');
 perform t_ok(t_count('select 1 from a01.project') = 1, 'viewer sees exactly org A project');
 perform t_ok(t_throws($q$insert into a01.project(organization_id,name) values ('00000000-0000-4000-8000-0000000000a1','x')$q$) is not null, 'viewer insert denied');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c2');
do $$ declare a uuid := '00000000-0000-4000-8000-0000000000a1'; b uuid := '00000000-0000-4000-8000-0000000000b2'; n int; begin
 perform t_ok(a01.can(a,'PROJECT','READ') and a01.can(a,'PROJECT','CREATE') and a01.can(a,'PROJECT','UPDATE') and a01.can(a,'PROJECT','DELETE'), 'FULL_ACCESS = CRUD');
 perform t_ok(not a01.can(a,'PROJECT','APPROVE'), 'FULL_ACCESS must not include APPROVE');
 perform t_ok(t_throws($q$insert into a01.project(organization_id,name) values ('00000000-0000-4000-8000-0000000000a1','mine')$q$) is null, 'editor inserts in A');
 perform t_ok(t_throws($q$insert into a01.project(organization_id,name) values ('00000000-0000-4000-8000-0000000000b2','nope')$q$) is not null, 'editor cannot insert in B');
 update a01.project set name='zz' where organization_id=b; get diagnostics n = row_count; perform t_ok(n=0, 'cross-tenant update touches 0 rows');
 delete from a01.project where name='mine'; get diagnostics n = row_count; perform t_ok(n=1, 'editor deletes own-org row');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c3');
do $$ declare a uuid := '00000000-0000-4000-8000-0000000000a1'; begin
 perform t_ok(a01.can(a,'PROJECT','READ') and a01.can(a,'PROJECT','APPROVE'), 'roles are additive');
 perform t_ok(not a01.can(a,'PROJECT','UPDATE'), 'no UPDATE from viewer+approver');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c4');
do $$ begin perform t_ok(not a01.can('00000000-0000-4000-8000-0000000000a1','PROJECT','READ'), 'B user cannot act in A'); perform t_ok(t_count('select 1 from a01.project')=1, 'B user sees only B'); end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c5');
do $$ begin perform t_ok(not a01.can('00000000-0000-4000-8000-0000000000a1','PROJECT','READ'), 'role without membership is false'); end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c6');
do $$ declare a uuid := '00000000-0000-4000-8000-0000000000a1'; begin
 perform t_ok(not a01.can(a,'PROJECT','READ'), 'non-member false');
 perform t_ok(not a01.can(null,'PROJECT','READ') and not a01.can(a,null,'READ') and not a01.can(a,'PROJECT',null), 'nulls are false, not errors');
 perform t_ok(not a01.can(a,'NOPE','READ') and not a01.can(a,'PROJECT','EXPORT'), 'unknown interface/privilege false');
end $$;
select t_su(); select t_act(null);
do $$ begin perform t_ok(not a01.can('00000000-0000-4000-8000-0000000000a1','PROJECT','READ'), 'no session is false'); end $$;
rollback;
