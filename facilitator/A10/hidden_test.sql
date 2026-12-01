insert into a10.organization values ('00000000-0000-4000-8000-0000000000a1'),('00000000-0000-4000-8000-0000000000b2'),('00000000-0000-4000-8000-0000000000e3');
insert into a10.membership values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c2'),('00000000-0000-4000-8000-0000000000e3','00000000-0000-4000-8000-0000000000c1');
insert into a10.ai_budget values ('00000000-0000-4000-8000-0000000000a1',1000000),('00000000-0000-4000-8000-0000000000b2',500000);
select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare org uuid := '00000000-0000-4000-8000-0000000000a1'; r bigint; h text := repeat('a',64); lid uuid; begin
 perform t_ok(a10.ai_check_and_record(org,'invoice_assistant',100,50,400000) = 600000, 'remaining after first call');
 perform t_ok(a10.ai_check_and_record(org,'ar_assistant',10,5,600000) = 0, 'exactly reaching the limit is allowed');
 perform t_ok(t_throws(format('select a10.ai_check_and_record(%L,%L,1,1,1)', org, 'x')) like '%BUDGET_EXCEEDED%', 'over budget raises BUDGET_EXCEEDED');
 perform t_ok((select count(*) from a10.ai_usage) = 2, 'nothing recorded on failure');
 perform t_ok(t_throws(format('select a10.ai_check_and_record(%L,%L,1,1,-5)', org, 'x')) is not null, 'negative cost rejected');
 perform t_ok(t_throws(format('select a10.ai_check_and_record(%L,%L,-1,1,1)', org, 'x')) is not null, 'negative tokens rejected');
 perform t_ok(t_throws(format('select a10.ai_check_and_record(%L,%L,1,1,1)', '00000000-0000-4000-8000-0000000000b2', 'x')) is not null, 'cannot spend another org''s budget');
 perform t_ok(t_throws(format('select a10.ai_check_and_record(%L,%L,1,1,1)', '00000000-0000-4000-8000-0000000000e3', 'x')) like '%NO_BUDGET%', 'organization without a budget: NO_BUDGET');
 perform t_ok(t_throws(format($q$insert into a10.ai_usage(organization_id,agent,tokens_in,tokens_out,cost_micros) values (%L,'x',0,0,0)$q$, org)) is not null, 'no direct usage insert');
 -- log
 lid := a10.log_ai_action(org, 'chat', 'invoice_assistant', array['find_customer','create_invoice_draft'], h);
 perform t_ok((select user_id from a10.ai_action_log where id = lid) = '00000000-0000-4000-8000-0000000000c1', 'user comes from the session');
 perform t_ok(t_throws(format('select a10.log_ai_action(%L,%L,%L,%L,%L)', org, 'chat', 'a', '{}', 'nothex')) is not null, 'bad hash rejected');
 perform t_ok(t_throws(format('select a10.log_ai_action(%L,%L,%L,%L,%L)', org, 'chat', 'a', '{}', upper(h))) is not null, 'uppercase hash rejected');
 perform t_ok(a10.log_ai_action(org, 'approval', null, null, null) is not null, 'hash and tools are optional');
 perform t_ok(t_throws(format('select a10.log_ai_action(%L,%L,%L,%L,%L)', '00000000-0000-4000-8000-0000000000b2', 'chat', 'a', '{}', h)) is not null, 'cannot log into another org');
 perform t_ok(t_throws(format($q$insert into a10.ai_action_log(organization_id,event) values (%L,'x')$q$, org)) is not null, 'no direct log insert');
 perform t_ok(not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'a10' and p.proname = 'log_ai_action' and p.proargnames::text ilike '%user%'), 'log function takes no user argument');
end $$;
select t_su();
do $$ begin
 perform t_ok(not exists (select 1 from information_schema.columns where table_schema = 'a10' and table_name = 'ai_action_log' and column_name ~* '(prompt|message|content|body|text|response|input|output)' and column_name <> 'content_sha256'), 'no column can hold content');
 perform t_ok(t_throws($q$update a10.ai_action_log set event = 'x'$q$) is not null, 'log immutable');
 perform t_ok(t_throws($q$delete from a10.ai_action_log$q$) is not null, 'log undeletable');
 -- month boundary: an old row does not count against this month
 insert into a10.ai_usage(organization_id,user_id,agent,tokens_in,tokens_out,cost_micros,created_at) values ('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c2','old',1,1,450000, date_trunc('month', now() at time zone 'utc') at time zone 'utc' - interval '1 second');
end $$;
select t_act('00000000-0000-4000-8000-0000000000c2');
do $$ begin
 perform t_ok(a10.ai_check_and_record('00000000-0000-4000-8000-0000000000b2','x',1,1,500000) = 0, 'last month''s usage does not count (limit 500000, spent 500000 this month)');
 perform t_ok(t_throws(format('select a10.ai_check_and_record(%L,%L,1,1,1)', '00000000-0000-4000-8000-0000000000b2', 'x')) like '%BUDGET_EXCEEDED%', 'now at the limit');
 perform t_ok(t_count('select 1 from a10.ai_usage') = 2 and t_count('select 1 from a10.ai_action_log') = 0, 'reads only own organization');
end $$;
select t_su(); select t_act(null);
do $$ begin perform t_ok(t_throws(format('select a10.ai_check_and_record(%L,%L,1,1,1)', '00000000-0000-4000-8000-0000000000a1', 'x')) is not null, 'no session cannot record'); end $$;
rollback;
