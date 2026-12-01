-- Prepended to every hidden test by scripts/grade.sh. Lives inside the test's transaction, so nothing persists.
-- t_act(user)   : become that signed-in user (role authenticated, session sub = user)
-- t_su()        : back to the superuser, no session
-- t_throws(sql) : run sql; returns the error message, or NULL when it succeeded
-- t_count(sql)  : row count of a select; permission/RLS errors count as 0 (the caller could read nothing)
-- t_ok(cond,msg): raise if cond is not true
begin;
create function public.t_act(u uuid) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', coalesce(u::text,''), true); execute 'set local role authenticated'; end $$;
create function public.t_su() returns void language plpgsql as $$
begin execute 'reset role'; perform set_config('request.jwt.claim.sub','',true); end $$;
create function public.t_throws(q text) returns text language plpgsql as $$
begin execute q; return null; exception when others then return sqlerrm; end $$;
create function public.t_count(q text) returns bigint language plpgsql as $$
declare n bigint; begin execute 'select count(*) from (' || q || ') s' into n; return n; exception when others then return 0; end $$;
create function public.t_ok(c boolean, msg text) returns void language plpgsql as $$
begin if c is not true then raise exception 'ASSERT FAILED: %', msg; end if; end $$;
