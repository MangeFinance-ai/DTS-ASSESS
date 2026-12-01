create table a03.journal (
  id uuid primary key default gen_random_uuid(), organization_id uuid not null references a03.organization,
  period_id uuid not null, idempotency_key text not null, reversal_of uuid references a03.journal(id),
  created_by uuid default auth.uid(), created_at timestamptz not null default now(),
  unique (organization_id, idempotency_key), foreign key (period_id, organization_id) references a03.accounting_period (id, organization_id));
create unique index journal_one_reversal on a03.journal (reversal_of) where reversal_of is not null;
create table a03.journal_line (
  id uuid primary key default gen_random_uuid(), journal_id uuid not null references a03.journal(id), account_id uuid not null references a03.account(id),
  debit numeric(14,2) not null default 0, credit numeric(14,2) not null default 0,
  check (debit >= 0 and credit >= 0 and (debit = 0 or credit = 0) and (debit + credit) > 0));
create function a03.trg_immutable() returns trigger language plpgsql as $$ begin raise exception 'POSTED_IMMUTABLE'; end $$;
create trigger journal_immutable before update or delete on a03.journal for each row execute function a03.trg_immutable();
create trigger line_immutable before update or delete on a03.journal_line for each row execute function a03.trg_immutable();
alter table a03.journal enable row level security; alter table a03.journal_line enable row level security;
create policy j_r on a03.journal for select to authenticated using (exists (select 1 from a03.membership m where m.organization_id = journal.organization_id and m.user_id = auth.uid()));
create policy l_r on a03.journal_line for select to authenticated using (exists (select 1 from a03.journal j join a03.membership m on m.organization_id = j.organization_id and m.user_id = auth.uid() where j.id = journal_line.journal_id));
grant select on a03.journal, a03.journal_line to authenticated;

create function a03.post_journal(p_org uuid, p_period uuid, p_key text, p_lines jsonb) returns uuid language plpgsql security definer set search_path = '' as $$
declare jid uuid; d numeric; c numeric; n int;
begin
  if auth.uid() is null or not exists (select 1 from a03.membership m where m.organization_id = p_org and m.user_id = auth.uid()) then raise exception 'NOT_A_MEMBER'; end if;
  if p_key is null or length(trim(p_key)) = 0 then raise exception 'KEY_REQUIRED'; end if;
  select id into jid from a03.journal where organization_id = p_org and idempotency_key = p_key;
  if found then return jid; end if;
  if not exists (select 1 from a03.accounting_period p where p.id = p_period and p.organization_id = p_org and p.status = 'open') then raise exception 'PERIOD_NOT_OPEN'; end if;
  select count(*), coalesce(sum(coalesce(x.debit,0)),0), coalesce(sum(coalesce(x.credit,0)),0) into n, d, c
    from jsonb_to_recordset(p_lines) as x(account_id uuid, debit numeric, credit numeric);
  if n < 2 then raise exception 'TOO_FEW_LINES'; end if;
  if d <> c then raise exception 'UNBALANCED'; end if;
  if exists (select 1 from jsonb_to_recordset(p_lines) as x(account_id uuid, debit numeric, credit numeric)
              where not exists (select 1 from a03.account a where a.id = x.account_id and a.organization_id = p_org)) then raise exception 'BAD_ACCOUNT'; end if;
  insert into a03.journal (organization_id, period_id, idempotency_key) values (p_org, p_period, p_key) returning id into jid;
  insert into a03.journal_line (journal_id, account_id, debit, credit)
    select jid, x.account_id, coalesce(x.debit,0), coalesce(x.credit,0) from jsonb_to_recordset(p_lines) as x(account_id uuid, debit numeric, credit numeric);
  return jid;
end $$;
create function a03.reverse_journal(p_journal_id uuid, p_period uuid, p_key text) returns uuid language plpgsql security definer set search_path = '' as $$
declare j a03.journal; rid uuid;
begin
  select * into j from a03.journal where id = p_journal_id;
  if not found or auth.uid() is null or not exists (select 1 from a03.membership m where m.organization_id = j.organization_id and m.user_id = auth.uid()) then raise exception 'NOT_FOUND'; end if;
  select id into rid from a03.journal where organization_id = j.organization_id and idempotency_key = p_key;
  if found then return rid; end if;
  if exists (select 1 from a03.journal where reversal_of = p_journal_id) then raise exception 'ALREADY_REVERSED'; end if;
  if not exists (select 1 from a03.accounting_period p where p.id = p_period and p.organization_id = j.organization_id and p.status = 'open') then raise exception 'PERIOD_NOT_OPEN'; end if;
  insert into a03.journal (organization_id, period_id, idempotency_key, reversal_of) values (j.organization_id, p_period, p_key, p_journal_id) returning id into rid;
  insert into a03.journal_line (journal_id, account_id, debit, credit) select rid, account_id, credit, debit from a03.journal_line where journal_id = p_journal_id;
  return rid;
end $$;
revoke all on function a03.post_journal(uuid,uuid,text,jsonb), a03.reverse_journal(uuid,uuid,text) from public;
grant execute on function a03.post_journal(uuid,uuid,text,jsonb), a03.reverse_journal(uuid,uuid,text) to authenticated;
