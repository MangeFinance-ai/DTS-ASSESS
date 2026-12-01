-- u1 creator (member), u2 member without role, u3 approver, u4 approver who also creates, u5 other org
insert into a04.organization values ('00000000-0000-4000-8000-0000000000a1'),('00000000-0000-4000-8000-0000000000b2');
insert into a04.membership values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1'),('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c2'),
 ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c3'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c5');
insert into a04.role_assignment values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c3','RULE_APPROVER');
insert into a04.rule_pack values ('00000000-0000-4000-8000-000000000b01','00000000-0000-4000-8000-0000000000a1','US','FICA'),('00000000-0000-4000-8000-000000000b02','00000000-0000-4000-8000-0000000000a1','IN','PF');
select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare p uuid := '00000000-0000-4000-8000-000000000b01'; org uuid := '00000000-0000-4000-8000-0000000000a1'; v1 uuid; v2 uuid; v3 uuid; begin
 perform t_ok(t_throws(format($q$insert into a04.rule_version(pack_id,organization_id,effective_from,effective_to,parameters) values (%L,%L,'2026-12-31','2026-01-01','{}')$q$, p, org)) is not null, 'bad date range rejected');
 perform t_ok(t_throws(format($q$insert into a04.rule_version(pack_id,organization_id,effective_from,parameters,status) values (%L,%L,'2026-01-01','{}','approved')$q$, p, org)) is not null, 'user cannot create approved');
 insert into a04.rule_version(pack_id,organization_id,effective_from,effective_to,parameters) values (p,org,'2026-01-01','2026-12-31','{"rate":0.0765}') returning id into v1;
 perform t_ok(t_throws(format('select a04.resolve_rule(%L,%L)', p, '2026-06-15')) like '%RULE_MISSING%', 'draft does not count: RULE_MISSING');
 perform t_ok(t_throws(format('select a04.approve_rule_version(%L)', v1)) is not null, 'creator without role cannot approve');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c2');
do $$ declare v uuid; begin select id into v from a04.rule_version limit 1;
 perform t_ok(t_throws(format('select a04.approve_rule_version(%L)', v)) is not null, 'member without role cannot approve');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c3');
do $$ declare p uuid := '00000000-0000-4000-8000-000000000b01'; org uuid := '00000000-0000-4000-8000-0000000000a1'; v1 uuid; v2 uuid; v3 uuid; mine uuid; begin
 select id into v1 from a04.rule_version where effective_from = '2026-01-01';
 perform t_ok(t_throws(format('select a04.approve_rule_version(%L)', v1)) is null, 'approver (not creator) approves');
 perform t_ok(t_throws(format('select a04.approve_rule_version(%L)', v1)) is not null, 'cannot approve twice');
 perform t_ok((a04.resolve_rule(p,'2026-06-15')->'parameters'->>'rate') = '0.0765', 'resolves the approved version');
 perform t_ok(a04.resolve_rule(p,'2026-01-01') is not null and a04.resolve_rule(p,'2026-12-31') is not null, 'end dates are inclusive');
 perform t_ok(t_throws(format('select a04.resolve_rule(%L,%L)', p, '2027-01-01')) like '%RULE_MISSING%', 'no rule for 2027 -> RULE_MISSING (no default)');
 perform t_ok(t_throws(format('select a04.resolve_rule(%L,%L)', p, '2025-12-31')) like '%RULE_MISSING%', 'no rule before the first version');
 -- the approver cannot approve what they created themselves
 insert into a04.rule_version(pack_id,organization_id,effective_from,parameters) values (p,org,'2027-01-01','{"rate":0.08}') returning id into mine;
 perform t_ok(t_throws(format('select a04.approve_rule_version(%L)', mine)) is not null, 'maker-checker: approver cannot approve own draft');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare p uuid := '00000000-0000-4000-8000-000000000b01'; org uuid := '00000000-0000-4000-8000-0000000000a1'; v1 uuid; v3 uuid; begin
 select id into v1 from a04.rule_version where effective_from = '2026-01-01';
 perform t_ok(t_throws(format($q$update a04.rule_version set parameters='{"rate":1}' where id=%L$q$, v1)) is not null, 'approved version immutable');
 perform t_ok(t_throws(format($q$delete from a04.rule_version where id=%L$q$, v1)) is not null, 'approved version undeletable');
 insert into a04.rule_version(pack_id,organization_id,effective_from,effective_to,parameters) values (p,org,'2026-12-01','2027-02-01','{"rate":0.09}') returning id into v3;
 perform t_ok(t_throws(format($q$update a04.rule_version set parameters='{"rate":0.091}' where id=%L$q$, v3)) is null, 'drafts are editable');
 perform t_ok(t_throws(format('select a04.resolve_rule(%L,%L)', '00000000-0000-4000-8000-000000000b02', '2026-06-15')) like '%RULE_MISSING%', 'other pack has its own rules');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c3');
do $$ declare v3 uuid; p uuid := '00000000-0000-4000-8000-000000000b01'; v4 uuid; begin
 select id into v3 from a04.rule_version where effective_from = '2026-12-01';
 perform t_ok(t_throws(format('select a04.approve_rule_version(%L)', v3)) is not null, 'overlapping approval fails');
 perform t_ok((select status from a04.rule_version where id = v3) = 'draft', 'failed approval changed nothing');
 select id into v4 from a04.rule_version where effective_from = '2027-01-01';
end $$;
-- a second person (u1) creates the next version; approver u3 approves it; history for 2026 must be unchanged
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare p uuid := '00000000-0000-4000-8000-000000000b01'; org uuid := '00000000-0000-4000-8000-0000000000a1'; v uuid; begin
 delete from a04.rule_version where effective_from = '2026-12-01';
 insert into a04.rule_version(pack_id,organization_id,effective_from,parameters) values (p,org,'2028-01-01','{"rate":0.0775}') returning id into v;
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c3');
do $$ declare p uuid := '00000000-0000-4000-8000-000000000b01'; v uuid; begin
 select id into v from a04.rule_version where effective_from = '2028-01-01'; perform a04.approve_rule_version(v);
 perform t_ok((a04.resolve_rule(p,'2028-06-01')->'parameters'->>'rate') = '0.0775', 'new version applies from its date');
 perform t_ok((a04.resolve_rule(p,'2026-06-15')->'parameters'->>'rate') = '0.0765', 'history unchanged: old date still resolves to the old version');
end $$;
select t_su();
do $$ begin perform t_ok(t_throws($q$update a04.rule_version set approved_by = created_by where status='approved'$q$) is not null, 'approved_by = created_by impossible at any level'); end $$;
select t_act('00000000-0000-4000-8000-0000000000c5');
do $$ begin
 perform t_ok(t_throws(format('select a04.resolve_rule(%L,%L)', '00000000-0000-4000-8000-000000000b01', '2026-06-15')) is not null, 'other org cannot resolve');
 perform t_ok(t_count('select 1 from a04.rule_version') = 0, 'other org reads no versions');
end $$;
rollback;
