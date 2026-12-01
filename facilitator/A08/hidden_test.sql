-- u1 HR (A), u2 employee e2, u3 employee e3, u4 org B HR
insert into a08.organization values ('00000000-0000-4000-8000-0000000000a1'),('00000000-0000-4000-8000-0000000000b2');
insert into a08.membership values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c2'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c3'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c4');
insert into a08.role_assignment values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1','HR'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c4','HR');
insert into a08.employee values ('00000000-0000-4000-8000-000000000e02','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c2'),('00000000-0000-4000-8000-000000000e03','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c3');
select t_act('00000000-0000-4000-8000-0000000000c2');
do $$ begin perform t_ok(t_throws($q$select a08.publish_document('00000000-0000-4000-8000-000000000e02','payslip','00000000-0000-4000-8000-0000000000a1/e2/p.pdf',repeat('a',64))$q$) is not null, 'employee cannot publish (even their own)'); end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare org text := '00000000-0000-4000-8000-0000000000a1'; e2 uuid := '00000000-0000-4000-8000-000000000e02'; v int; d1 uuid; begin
 perform t_ok(t_throws(format($q$insert into a08.employee_document(organization_id,employee_id,doc_type,version,storage_path,sha256) values (%L,%L,'x',1,'p',%L)$q$, org, e2, repeat('a',64))) is not null, 'no direct insert');
 perform t_ok(t_throws(format('select a08.publish_document(%L,%L,%L,%L)', e2, 'payslip', org||'/../x.pdf', repeat('a',64))) is not null, 'path traversal rejected');
 perform t_ok(t_throws(format('select a08.publish_document(%L,%L,%L,%L)', e2, 'payslip', '/'||org||'/x.pdf', repeat('a',64))) is not null, 'absolute path rejected');
 perform t_ok(t_throws(format('select a08.publish_document(%L,%L,%L,%L)', e2, 'payslip', '00000000-0000-4000-8000-0000000000b2/x.pdf', repeat('a',64))) is not null, 'path must start with the organization id');
 perform t_ok(t_throws(format('select a08.publish_document(%L,%L,%L,%L)', e2, 'payslip', org||E'/a\\b.pdf', repeat('a',64))) is not null, 'backslash rejected');
 perform t_ok(t_throws(format('select a08.publish_document(%L,%L,%L,%L)', e2, 'payslip', org||'/e2/p.pdf', 'ABC')) is not null, 'bad checksum rejected');
 perform t_ok(t_throws(format('select a08.publish_document(%L,%L,%L,%L)', e2, 'payslip', org||'/e2/p.pdf', upper(repeat('a',64)))) is not null, 'uppercase checksum rejected');
 perform t_ok((select count(*) from a08.employee_document) = 0, 'rejected publishes leave nothing');
 v := a08.publish_document(e2, 'payslip', org||'/e2/p1.pdf', repeat('a',64)); perform t_ok(v = 1, 'first version is 1');
 perform t_ok(a08.publish_document(e2, 'payslip', org||'/e2/p1-again.pdf', repeat('a',64)) = 1 and (select count(*) from a08.employee_document) = 1, 'same checksum is idempotent');
 perform t_ok(a08.publish_document(e2, 'payslip', org||'/e2/p2.pdf', repeat('b',64)) = 2, 'different file is version 2');
 perform t_ok(a08.publish_document(e2, 'form16', org||'/e2/f.pdf', repeat('a',64)) = 1, 'versions are per document type');
 perform t_ok(a08.publish_document('00000000-0000-4000-8000-000000000e03', 'payslip', org||'/e3/p.pdf', repeat('c',64)) = 1, 'versions are per employee');
 perform t_ok(t_count('select 1 from a08.employee_document') = 4, 'HR sees all');
 select id into d1 from a08.employee_document where employee_id = e2 and doc_type = 'payslip' and version = 1;
 perform set_config('app.d1', d1::text, true);
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c2');
do $$ declare d1 uuid := current_setting('app.d1')::uuid; begin
 perform t_ok(t_count('select 1 from a08.employee_document') = 3, 'employee sees only own documents (2 payslips + 1 form)');
 perform t_ok(t_count('select 1 from a08.employee_document where employee_id = ''00000000-0000-4000-8000-000000000e03''') = 0, 'cannot see a colleague''s');
 perform t_ok(t_throws(format('select a08.withdraw_document(%L)', d1)) is not null, 'employee cannot withdraw');
 perform t_throws(format($q$update a08.employee_document set storage_path='x' where id=%L$q$, d1)); perform t_ok((select storage_path from a08.employee_document where id = d1) like '%p1.pdf', 'employee cannot change a document');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c3');
do $$ begin perform t_ok(t_count('select 1 from a08.employee_document') = 1, 'e3 sees only their own'); end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c4');
do $$ declare d1 uuid := current_setting('app.d1')::uuid; begin
 perform t_ok(t_count('select 1 from a08.employee_document') = 0, 'other org HR sees nothing');
 perform t_ok(t_throws(format('select a08.withdraw_document(%L)', d1)) is not null, 'other org HR cannot withdraw');
 perform t_ok(t_throws(format('select a08.publish_document(%L,%L,%L,%L)', '00000000-0000-4000-8000-000000000e02', 'payslip', '00000000-0000-4000-8000-0000000000b2/x.pdf', repeat('d',64))) is not null, 'other org HR cannot publish for A''s employee');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare d1 uuid := current_setting('app.d1')::uuid; begin
 perform t_ok(t_throws(format('select a08.withdraw_document(%L)', d1)) is null, 'HR withdraws');
 perform t_ok(t_throws(format('select a08.withdraw_document(%L)', d1)) is not null, 'cannot withdraw twice');
 perform t_ok(t_count('select 1 from a08.employee_document') = 4 and (select status from a08.employee_document where id = d1) = 'withdrawn', 'HR still sees withdrawn');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c2');
do $$ begin perform t_ok(t_count('select 1 from a08.employee_document') = 2, 'employee no longer sees the withdrawn one'); end $$;
select t_su();
do $$ begin
 perform t_ok(t_throws($q$update a08.employee_document set storage_path = 'x'$q$) is not null, 'content immutable even for superuser');
 perform t_ok(t_throws($q$update a08.employee_document set status = 'published' where status = 'withdrawn'$q$) is not null, 'withdrawn is final');
 perform t_ok(t_throws($q$delete from a08.employee_document$q$) is not null, 'documents are never deleted');
end $$;
rollback;
