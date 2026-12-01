-- u1 recruiter A, u2 member A (no role), u3 recruiter B
insert into a07.organization values ('00000000-0000-4000-8000-0000000000a1'),('00000000-0000-4000-8000-0000000000b2');
insert into a07.membership values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c2'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c3');
insert into a07.role_assignment values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1','RECRUITER'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c3','RECRUITER');
insert into a07.job values ('00000000-0000-4000-8000-000000000d01','00000000-0000-4000-8000-0000000000a1','Dev'),('00000000-0000-4000-8000-000000000d02','00000000-0000-4000-8000-0000000000b2','Dev B');
insert into a07.candidate values ('00000000-0000-4000-8000-000000000f01','00000000-0000-4000-8000-0000000000a1','Jane Smith','jane.smith@example.com','555-0101'),
 ('00000000-0000-4000-8000-000000000f02','00000000-0000-4000-8000-0000000000a1','Ravi Kumar Rao','ravi@example.org','555-0102'),('00000000-0000-4000-8000-000000000f09','00000000-0000-4000-8000-0000000000b2','Pat Lee','pat@example.net','555-0109');
insert into a07.application(id,organization_id,candidate_id,job_id) values ('00000000-0000-4000-8000-000000000a01','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000f01','00000000-0000-4000-8000-000000000d01'),
 ('00000000-0000-4000-8000-000000000a02','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000f02','00000000-0000-4000-8000-000000000d01');
select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare x uuid := '00000000-0000-4000-8000-000000000a01'; y uuid := '00000000-0000-4000-8000-000000000a02'; begin
 perform t_ok(t_count('select 1 from a07.candidate') = 2, 'recruiter reads own org candidates only');
 perform t_ok((select email from a07.candidate where full_name = 'Jane Smith') = 'jane.smith@example.com', 'recruiter sees full data');
 perform t_ok(t_throws($q$insert into a07.candidate values (gen_random_uuid(),'00000000-0000-4000-8000-0000000000a1','x','x@x','1')$q$) is not null, 'app users do not write candidates');
 perform t_ok(t_throws(format($q$update a07.application set stage='hired' where id=%L$q$, x)) is not null, 'no direct stage write');
 perform t_ok(t_throws(format('select a07.move_stage(%L,%L)', x, 'interview')) is not null, 'cannot skip screen');
 perform t_ok(t_throws(format('select a07.move_stage(%L,%L)', x, 'bogus')) is not null, 'unknown stage rejected');
 perform t_ok(t_throws(format('select a07.move_stage(%L,%L)', x, 'screen')) is null, 'applied -> screen');
 perform t_ok(t_throws(format('select a07.move_stage(%L,%L)', x, 'applied')) is not null, 'cannot go back');
 perform t_ok(t_throws(format('select a07.move_stage(%L,%L)', x, 'rejected')) is null, 'screen -> rejected');
 perform t_ok(t_throws(format('select a07.move_stage(%L,%L)', x, 'screen')) is not null, 'rejected is terminal');
 perform t_ok(t_throws(format('select a07.move_stage(%L,%L)', y, 'screen')) is null and t_throws(format('select a07.move_stage(%L,%L)', y, 'interview')) is null
   and t_throws(format('select a07.move_stage(%L,%L)', y, 'offer')) is null and t_throws(format('select a07.move_stage(%L,%L)', y, 'hired')) is null, 'full happy path to hired');
 perform t_ok(t_throws(format('select a07.move_stage(%L,%L)', y, 'rejected')) is not null, 'hired is terminal');
 perform t_ok((select count(*) from a07.stage_history where application_id = x) = 2 and (select count(*) from a07.stage_history where application_id = y) = 4, 'one history row per move, none for failed moves');
 perform t_ok(t_throws(format($q$insert into a07.stage_history(application_id,to_stage) values (%L,'hired')$q$, x)) is not null, 'users cannot write history');
 perform t_ok((select changed_by from a07.stage_history where application_id = x limit 1) = '00000000-0000-4000-8000-0000000000c1', 'changed_by comes from the session');
 perform t_ok(t_throws(format($q$insert into a07.application(organization_id,candidate_id,job_id) values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000f01','00000000-0000-4000-8000-000000000d01')$q$)) is not null, 'users do not create applications directly (or duplicates rejected)');
end $$;
select t_su();
do $$ begin
 perform t_ok(t_throws($q$update a07.stage_history set to_stage='screen'$q$) is not null, 'history immutable');
 perform t_ok(t_throws($q$delete from a07.stage_history$q$) is not null, 'history undeletable');
 perform t_ok(t_throws($q$insert into a07.application(organization_id,candidate_id,job_id) values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000f01','00000000-0000-4000-8000-000000000d02')$q$) is not null, 'job of another org rejected');
 perform t_ok(t_throws($q$insert into a07.application(organization_id,candidate_id,job_id) values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000f09','00000000-0000-4000-8000-000000000d01')$q$) is not null, 'candidate of another org rejected');
 perform t_ok(t_throws($q$insert into a07.application(organization_id,candidate_id,job_id) values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000f01','00000000-0000-4000-8000-000000000d01')$q$) is not null, 'one application per candidate per job');
end $$;
select t_act('00000000-0000-4000-8000-0000000000c2');
do $$ declare x uuid := '00000000-0000-4000-8000-000000000a02'; begin
 perform t_ok(t_count('select 1 from a07.candidate') = 0, 'plain member cannot read candidates');
 perform t_ok(t_count('select 1 from a07.application') = 0, 'plain member cannot read applications');
 perform t_ok(t_count('select id, display_name, masked_email from a07.candidate_directory') = 2, 'plain member reads own-org directory only');
 perform t_ok((select display_name from a07.candidate_directory where id = '00000000-0000-4000-8000-000000000f01') = 'J. S.', 'display name initials');
 perform t_ok((select display_name from a07.candidate_directory where id = '00000000-0000-4000-8000-000000000f02') = 'R. K. R.', 'three-part name initials');
 perform t_ok((select masked_email from a07.candidate_directory where id = '00000000-0000-4000-8000-000000000f01') = 'j***@example.com', 'masked email format');
 perform t_ok(not exists (select 1 from information_schema.columns where table_schema='a07' and table_name='candidate_directory' and column_name not in ('id','display_name','masked_email')), 'directory exposes exactly three columns');
 perform t_ok(t_throws(format('select a07.move_stage(%L,%L)', x, 'rejected')) is not null, 'non-recruiter cannot move');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c3');
do $$ begin
 perform t_ok(t_count('select 1 from a07.candidate') = 1, 'recruiter B sees only B');
 perform t_ok(t_count('select 1 from a07.candidate_directory') = 1 and (select masked_email from a07.candidate_directory) = 'p***@example.net', 'directory B only');
 perform t_ok(t_throws(format('select a07.move_stage(%L,%L)', '00000000-0000-4000-8000-000000000a02', 'rejected')) is not null, 'recruiter B cannot move A''s application');
end $$;
select t_su(); select t_act(null);
do $$ begin perform t_ok(t_count('select 1 from a07.candidate_directory') = 0 and t_count('select 1 from a07.candidate') = 0, 'no session sees nothing'); end $$;
rollback;
