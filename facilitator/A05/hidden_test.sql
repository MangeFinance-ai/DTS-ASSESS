-- u1 PREPARER+ADMIN, u2 ADMIN, u3 member no role, u4 PREPARER only, u5 other org admin
insert into a05.organization values ('00000000-0000-4000-8000-0000000000a1'),('00000000-0000-4000-8000-0000000000b2');
insert into a05.membership values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c2'),
 ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c3'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c4'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c5');
insert into a05.role_assignment values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1','PAYROLL_PREPARER'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1','PAYROLL_ADMIN'),
 ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c2','PAYROLL_ADMIN'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c4','PAYROLL_PREPARER'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c5','PAYROLL_ADMIN');
insert into a05.legal_entity values ('00000000-0000-4000-8000-000000000e01','00000000-0000-4000-8000-0000000000a1','US'),('00000000-0000-4000-8000-000000000e03','00000000-0000-4000-8000-0000000000b2','IN');
select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare org uuid := '00000000-0000-4000-8000-0000000000a1'; e uuid := '00000000-0000-4000-8000-000000000e01'; r uuid; r2 uuid; r3 uuid; begin
 perform t_ok(t_throws(format($q$insert into a05.payroll_run(organization_id,legal_entity_id,period_start,period_end) values (%L,%L,'2026-03-01','2026-03-31')$q$, org, '00000000-0000-4000-8000-000000000e03')) is not null, 'entity of another org rejected');
 perform t_ok(t_throws(format($q$insert into a05.payroll_run(organization_id,legal_entity_id,period_start,period_end) values (%L,%L,'2026-03-31','2026-03-01')$q$, org, e)) is not null, 'bad period rejected');
 perform t_ok(t_throws(format($q$insert into a05.payroll_run(organization_id,legal_entity_id,period_start,period_end,status) values (%L,%L,'2026-03-01','2026-03-31','approved')$q$, org, e)) is not null, 'cannot create approved run');
 perform t_ok(t_throws(format($q$insert into a05.payroll_run(organization_id,legal_entity_id,period_start,period_end,prepared_by) values (%L,%L,'2026-03-01','2026-03-31','00000000-0000-4000-8000-0000000000c2')$q$, org, e)) is not null, 'cannot spoof prepared_by');
 insert into a05.payroll_run(organization_id,legal_entity_id,period_start,period_end) values (org,e,'2026-03-01','2026-03-31') returning id into r;
 perform t_ok((select prepared_by from a05.payroll_run where id = r) = '00000000-0000-4000-8000-0000000000c1', 'prepared_by is the session user');
 perform t_ok(t_throws(format($q$insert into a05.payroll_run(organization_id,legal_entity_id,period_start,period_end) values (%L,%L,'2026-03-01','2026-03-31')$q$, org, e)) is not null, 'second active run for same entity+period rejected');
 perform t_ok(t_throws(format($q$update a05.payroll_run set status='approved' where id=%L$q$, r)) is not null, 'no direct status update');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'approved')) is not null, 'draft -> approved is illegal');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'posted')) is not null, 'draft -> posted is illegal');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'calculated')) is null, 'draft -> calculated');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'draft')) is null, 'calculated -> draft (returned)');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'calculated')) is null, 'back to calculated');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'approved')) like '%MAKER_CHECKER%' or t_throws(format('select a05.advance_run(%L,%L)', r, 'approved')) is not null, 'preparer cannot approve (even as admin)');
 perform t_ok((select status from a05.payroll_run where id = r) = 'calculated', 'failed self-approval changed nothing');
 -- cancel then a new run for the same period is allowed
 insert into a05.payroll_run(organization_id,legal_entity_id,period_start,period_end) values (org,e,'2026-04-01','2026-04-30') returning id into r2;
 perform a05.advance_run(r2,'cancelled');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r2, 'draft')) is not null, 'cancelled run is frozen');
 perform t_ok(t_throws(format($q$insert into a05.payroll_run(organization_id,legal_entity_id,period_start,period_end) values (%L,%L,'2026-04-01','2026-04-30')$q$, org, e)) is null, 'cancelled run does not block a new one');
 perform t_throws(format($q$delete from a05.payroll_run where id=%L$q$, r2)); perform t_ok(exists (select 1 from a05.payroll_run where id = r2), 'cancelled run cannot be deleted');
 -- a draft can be deleted
 insert into a05.payroll_run(organization_id,legal_entity_id,period_start,period_end) values (org,e,'2026-05-01','2026-05-31') returning id into r3;
 perform t_ok(t_throws(format($q$delete from a05.payroll_run where id=%L$q$, r3)) is null, 'draft can be deleted');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c3');
do $$ declare r uuid; begin select id into r from a05.payroll_run where period_start = '2026-03-01';
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'draft')) is not null, 'member without role cannot move a run'); end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c4');
do $$ declare r uuid; begin select id into r from a05.payroll_run where period_start = '2026-03-01';
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'approved')) is not null, 'preparer role alone cannot approve'); end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c5');
do $$ declare r uuid; begin select id into r from a05.payroll_run where period_start = '2026-03-01';
 perform t_ok(t_count('select 1 from a05.payroll_run') = 0, 'other org sees no runs');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'approved')) is not null, 'other org admin cannot approve'); end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c2');
do $$ declare r uuid; begin select id into r from a05.payroll_run where period_start = '2026-03-01';
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'posted')) is not null, 'calculated -> posted illegal');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'approved')) is null, 'a different admin approves');
 perform t_ok((select approved_by from a05.payroll_run where id = r) = '00000000-0000-4000-8000-0000000000c2' and (select approved_at from a05.payroll_run where id = r) is not null, 'approver recorded');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'cancelled')) is not null, 'cannot cancel after approval');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'draft')) is not null, 'cannot go back from approved');
 perform t_throws(format($q$delete from a05.payroll_run where id=%L$q$, r)); perform t_ok(exists (select 1 from a05.payroll_run where id = r), 'approved run cannot be deleted');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'posted')) is null, 'approved -> posted');
 perform t_ok(t_throws(format('select a05.advance_run(%L,%L)', r, 'cancelled')) is not null, 'posted is final');
end $$;
select t_su();
do $$ begin
 perform t_ok(t_throws($q$update a05.payroll_run set period_end = period_end + 1 where status = 'posted'$q$) is not null, 'posted run cannot be edited even by superuser');
 perform t_ok(t_throws($q$update a05.payroll_run set approved_by = prepared_by where status = 'posted'$q$) is not null, 'approved_by = prepared_by impossible');
end $$;
rollback;
