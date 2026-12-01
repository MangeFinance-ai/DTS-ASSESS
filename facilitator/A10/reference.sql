create table a10.ai_usage (id bigint generated always as identity primary key, organization_id uuid not null references a10.organization, user_id uuid not null default auth.uid(),
  agent text not null, tokens_in int not null check (tokens_in >= 0), tokens_out int not null check (tokens_out >= 0), cost_micros bigint not null check (cost_micros >= 0), created_at timestamptz not null default now());
create index on a10.ai_usage (organization_id, created_at);
create table a10.ai_action_log (id uuid primary key default gen_random_uuid(), organization_id uuid not null references a10.organization, user_id uuid not null default auth.uid(),
  event text not null, agent text, tool_names text[], content_sha256 text check (content_sha256 is null or content_sha256 ~ '^[0-9a-f]{64}$'), created_at timestamptz not null default now());
create function a10.trg_log_immutable() returns trigger language plpgsql as $$ begin raise exception 'LOG_APPEND_ONLY'; end $$;
create trigger log_immutable before update or delete on a10.ai_action_log for each row execute function a10.trg_log_immutable();
alter table a10.ai_usage enable row level security; alter table a10.ai_action_log enable row level security;
create policy u_r on a10.ai_usage for select to authenticated using (exists (select 1 from a10.membership m where m.organization_id = ai_usage.organization_id and m.user_id = auth.uid()));
create policy l_r on a10.ai_action_log for select to authenticated using (exists (select 1 from a10.membership m where m.organization_id = ai_action_log.organization_id and m.user_id = auth.uid()));
grant select on a10.ai_usage, a10.ai_action_log to authenticated;
create function a10.ai_check_and_record(p_org uuid, p_agent text, p_tokens_in int, p_tokens_out int, p_cost_micros bigint) returns bigint language plpgsql security definer set search_path = '' as $$
declare lim bigint; used bigint;
begin
  if auth.uid() is null or not exists (select 1 from a10.membership m where m.organization_id = p_org and m.user_id = auth.uid()) then raise exception 'NOT_A_MEMBER'; end if;
  select monthly_limit_micros into lim from a10.ai_budget where organization_id = p_org for update;
  if not found then raise exception 'NO_BUDGET'; end if;
  select coalesce(sum(cost_micros), 0) into used from a10.ai_usage where organization_id = p_org and created_at >= date_trunc('month', now() at time zone 'utc') at time zone 'utc';
  if used + p_cost_micros > lim then raise exception 'BUDGET_EXCEEDED'; end if;
  insert into a10.ai_usage (organization_id, agent, tokens_in, tokens_out, cost_micros) values (p_org, p_agent, p_tokens_in, p_tokens_out, p_cost_micros);
  return lim - used - p_cost_micros;
end $$;
create function a10.log_ai_action(p_org uuid, p_event text, p_agent text, p_tools text[], p_content_sha256 text) returns uuid language plpgsql security definer set search_path = '' as $$
declare id uuid;
begin
  if auth.uid() is null or not exists (select 1 from a10.membership m where m.organization_id = p_org and m.user_id = auth.uid()) then raise exception 'NOT_A_MEMBER'; end if;
  insert into a10.ai_action_log (organization_id, event, agent, tool_names, content_sha256) values (p_org, p_event, p_agent, p_tools, p_content_sha256) returning ai_action_log.id into id;
  return id;
end $$;
revoke all on function a10.ai_check_and_record(uuid,text,int,int,bigint), a10.log_ai_action(uuid,text,text,text[],text) from public;
grant execute on function a10.ai_check_and_record(uuid,text,int,int,bigint), a10.log_ai_action(uuid,text,text,text[],text) to authenticated;
