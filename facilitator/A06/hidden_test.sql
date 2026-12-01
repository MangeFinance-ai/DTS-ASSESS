-- u1 employee e1 (manager e2), u2 manager e2, u3 colleague e3, u4 HR + employee e4, u5 other org
insert into a06.organization values ('00000000-0000-4000-8000-0000000000a1'),('00000000-0000-4000-8000-0000000000b2');
insert into a06.membership values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c2'),
 ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c3'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c4'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c5');
insert into a06.employee values ('00000000-0000-4000-8000-000000000e02','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c2',null),
 ('00000000-0000-4000-8000-000000000e01','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1','00000000-0000-4000-8000-000000000e02'),
 ('00000000-0000-4000-8000-000000000e03','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c3',null),
 ('00000000-0000-4000-8000-000000000e04','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c4',null);
insert into a06.role_assignment values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c4','HR');
select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare org uuid := '00000000-0000-4000-8000-0000000000a1'; e1 uuid := '00000000-0000-4000-8000-000000000e01'; e3 uuid := '00000000-0000-4000-8000-000000000e03'; t uuid; begin
 perform t_ok(t_throws(format($q$insert into a06.timesheet(organization_id,employee_id,week_start,hours) values (%L,%L,'2026-03-03',40)$q$, org, e1)) is not null, 'week_start must be a Monday');
 perform t_ok(t_throws(format($q$insert into a06.timesheet(organization_id,employee_id,week_start,hours) values (%L,%L,'2026-03-02',200)$q$, org, e1)) is not null, 'hours > 168 rejected');
 perform t_ok(t_throws(format($q$insert into a06.timesheet(organization_id,employee_id,week_start,hours) values (%L,%L,'2026-03-02',40)$q$, org, e3)) is not null, 'cannot create for someone else');
 perform t_ok(t_throws(format($q$insert into a06.timesheet(organization_id,employee_id,week_start,hours,status) values (%L,%L,'2026-03-02',40,'approved')$q$, org, e1)) is not null, 'cannot create approved');
 insert into a06.timesheet(organization_id,employee_id,week_start,hours) values (org,e1,'2026-03-02',40) returning id into t;
 perform t_ok(t_throws(format($q$insert into a06.timesheet(organization_id,employee_id,week_start,hours) values (%L,%L,'2026-03-02',8)$q$, org, e1)) is not null, 'one timesheet per employee per week');
 perform t_ok(t_throws(format($q$update a06.timesheet set hours=41 where id=%L$q$, t)) is null, 'owner edits own draft');
 perform t_ok(t_throws(format('select a06.approve_timesheet(%L)', t)) is not null, 'cannot approve a draft');
 perform a06.submit_timesheet(t);
 perform t_ok(t_throws(format('select a06.submit_timesheet(%L)', t)) is not null, 'cannot submit twice');
 perform t_ok(t_throws(format($q$update a06.timesheet set hours=1 where id=%L$q$, t)) is not null or (select hours from a06.timesheet where id=t) = 41, 'no edit after submit');
 perform t_ok(t_throws(format($q$update a06.timesheet set status='approved' where id=%L$q$, t)) is not null, 'no direct status write');
 perform t_ok(t_throws(format('select a06.approve_timesheet(%L)', t)) is not null, 'employee cannot approve own');
 perform t_ok(t_count('select 1 from a06.outbox') = 0, 'app user cannot read the outbox');
 insert into a06.timesheet(organization_id,employee_id,week_start,hours) values (org,e1,'2026-03-23',10) returning id into t;
 perform set_config('app.t2', t::text, true);
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c3');
do $$ declare t uuid; begin select id into t from a06.timesheet limit 1;
 perform t_ok(t_count('select 1 from a06.timesheet') = 0, 'colleague sees nothing');
 perform t_ok(t_throws(format('select a06.approve_timesheet(%L)', t)) is not null, 'colleague cannot approve'); end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c5');
do $$ declare t uuid; begin select id into t from a06.timesheet limit 1;
 perform t_ok(t_count('select 1 from a06.timesheet') = 0, 'other org sees nothing');
 perform t_ok(t_throws(format('select a06.approve_timesheet(%L)', t)) is not null, 'other org cannot approve'); end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c2');
do $$ declare t uuid; begin select id into t from a06.timesheet limit 1;
 perform t_ok(t_count('select 1 from a06.timesheet') = 2, 'manager sees direct report');
 perform t_ok(t_throws(format('select a06.approve_timesheet(%L)', current_setting('app.t2')::uuid)) is not null, 'manager cannot approve a draft');
 perform t_ok((select status from a06.timesheet where id = current_setting('app.t2')::uuid) = 'draft', 'draft stays a draft');
 perform t_ok(t_throws(format('select a06.approve_timesheet(%L)', t)) is null, 'manager approves');
 perform t_ok(t_throws(format('select a06.approve_timesheet(%L)', t)) is not null, 'cannot approve twice');
end $$;
select t_su();
do $$ declare t uuid; p jsonb; begin select id into t from a06.timesheet where week_start='2026-03-02';
 perform t_ok((select count(*) from a06.outbox) = 1, 'exactly one event after double approval attempt');
 select payload into p from a06.outbox;
 perform t_ok((select event_type from a06.outbox) = 'TimesheetApproved.v1', 'event type');
 perform t_ok(p->>'timesheet_id' = t::text and p->>'employee_id' = '00000000-0000-4000-8000-000000000e01' and p->>'week_start' = '2026-03-02' and (p->>'hours')::numeric = 41, 'payload fields');
 perform t_ok((select idempotency_key from a06.outbox) = 'timesheet:' || t || ':approved', 'idempotency key format');
 perform t_ok(t_throws($q$update a06.timesheet set hours = 1 where status='approved'$q$) is not null, 'approved timesheet is final');
end $$;
-- HR: sees all, approves others, never self
select t_act('00000000-0000-4000-8000-0000000000c4');
do $$ declare org uuid := '00000000-0000-4000-8000-0000000000a1'; t4 uuid; begin
 perform t_ok(t_count('select 1 from a06.timesheet') = 2, 'HR sees the organization');
 insert into a06.timesheet(organization_id,employee_id,week_start,hours) values (org,'00000000-0000-4000-8000-000000000e04','2026-03-09',30) returning id into t4;
 perform a06.submit_timesheet(t4);
 perform t_ok(t_throws(format('select a06.approve_timesheet(%L)', t4)) is not null, 'HR cannot approve own timesheet');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare org uuid := '00000000-0000-4000-8000-0000000000a1'; t uuid; begin
 insert into a06.timesheet(organization_id,employee_id,week_start,hours) values (org,'00000000-0000-4000-8000-000000000e01','2026-03-16',20) returning id into t; perform a06.submit_timesheet(t);
 perform set_config('app.t', t::text, true); end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c4');
do $$ declare t uuid := current_setting('app.t')::uuid; begin
 perform t_ok(t_throws(format('select a06.approve_timesheet(%L)', t)) is null, 'HR approves someone else''s timesheet'); end $$;
select t_su();
do $$ begin perform t_ok((select count(*) from a06.outbox) = 2, 'second approval wrote exactly one more event'); end $$;
rollback;
