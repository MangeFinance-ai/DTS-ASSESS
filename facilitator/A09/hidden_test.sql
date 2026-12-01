insert into a09.organization values ('00000000-0000-4000-8000-0000000000a1'),('00000000-0000-4000-8000-0000000000b2');
insert into a09.membership values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c2');
insert into a09.customer values ('00000000-0000-4000-8000-000000000c01','00000000-0000-4000-8000-0000000000a1','Acme'),('00000000-0000-4000-8000-000000000c02','00000000-0000-4000-8000-0000000000a1','Beta'),('00000000-0000-4000-8000-000000000c09','00000000-0000-4000-8000-0000000000b2','Other');
-- as of 2026-06-30
insert into a09.invoice values
 ('00000000-0000-4000-8000-0000000001a1','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000c01','A1','2026-06-30',1000,'issued'),
 ('00000000-0000-4000-8000-0000000001a2','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000c01','A2','2026-06-29',500,'issued'),
 ('00000000-0000-4000-8000-0000000001a3','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000c01','A3','2026-05-31',300,'issued'),
 ('00000000-0000-4000-8000-0000000001a4','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000c01','A4','2026-05-30',200,'issued'),
 ('00000000-0000-4000-8000-0000000001a5','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000c02','A5','2026-05-01',400,'issued'),
 ('00000000-0000-4000-8000-0000000001a6','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000c02','A6','2026-04-30',700,'issued'),
 ('00000000-0000-4000-8000-0000000001a7','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000c02','A7','2026-03-31',900,'issued'),
 ('00000000-0000-4000-8000-0000000001a8','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000c02','A8','2026-01-01',5000,'void'),
 ('00000000-0000-4000-8000-0000000001a9','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000c01','A9','2026-02-01',250,'issued'),
 ('00000000-0000-4000-8000-0000000001aa','00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-000000000c02','A10','2026-04-01',10,'issued'),
 ('00000000-0000-4000-8000-0000000001b1','00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-000000000c09','B1','2026-01-01',777,'issued');
insert into a09.receipt_allocation(invoice_id,amount,allocated_on) values
 ('00000000-0000-4000-8000-0000000001a5',100,'2026-06-01'),('00000000-0000-4000-8000-0000000001a7',900,'2026-07-05'),('00000000-0000-4000-8000-0000000001a9',250,'2026-03-01');
select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare org uuid := '00000000-0000-4000-8000-0000000000a1'; r record; n int; pid uuid; begin
 select count(*) into n from a09.ar_aging(org,'2026-06-30'); perform t_ok(n = 2, 'two customers with money outstanding: '||n);
 select * into r from a09.ar_aging(org,'2026-06-30') where customer_name = 'Acme';
 perform t_ok(r.customer_id = '00000000-0000-4000-8000-000000000c01', 'customer id');
 perform t_ok(r.current_amt = 1000, 'due today is current: '||r.current_amt);
 perform t_ok(r.d1_30 = 800, '1 and 30 days late: '||r.d1_30);
 perform t_ok(r.d31_60 = 200, '31 days late: '||r.d31_60);
 perform t_ok(r.d61_90 = 0 and r.d90_plus = 0, 'Acme has nothing older');
 perform t_ok(r.total_outstanding = 2000, 'Acme total (paid A9 excluded): '||r.total_outstanding);
 select * into r from a09.ar_aging(org,'2026-06-30') where customer_name = 'Beta';
 perform t_ok(r.current_amt = 0 and r.d1_30 = 0, 'Beta nothing current/1-30');
 perform t_ok(r.d31_60 = 300, '60 days late, partly paid: '||r.d31_60);
 perform t_ok(r.d61_90 = 710, '61 and 90 days late: '||r.d61_90);
 perform t_ok(r.d90_plus = 900, '91 days late; allocation after as-of date ignored: '||r.d90_plus);
 perform t_ok(r.total_outstanding = 1910, 'Beta total, void excluded: '||r.total_outstanding);
 perform t_ok((select bool_and(current_amt + d1_30 + d31_60 + d61_90 + d90_plus = total_outstanding) from a09.ar_aging(org,'2026-06-30')), 'buckets add up on every row');
 perform t_ok((select array_agg(customer_name order by customer_name) = array_agg(customer_name) from a09.ar_aging(org,'2026-06-30')) and (select min(customer_name) from a09.ar_aging(org,'2026-06-30')) = 'Acme', 'ordered by customer name');
 perform t_ok((select array_agg(p.parameter_name::text order by p.ordinal_position) from information_schema.routines r2 join information_schema.parameters p on p.specific_name = r2.specific_name where r2.routine_schema = 'a09' and r2.routine_name = 'ar_aging' and p.parameter_mode = 'OUT')
   = array['customer_id','customer_name','current_amt','d1_30','d31_60','d61_90','d90_plus','total_outstanding'], 'exact output columns in order') ;
 -- as of a later date the late allocation counts and the paid invoice is gone
 perform t_ok((select total_outstanding from a09.ar_aging(org,'2026-07-10') where customer_name = 'Beta') = 1010, 'later as-of includes the 2026-07-05 allocation: 1910 - 900');
 -- proposals
 perform t_ok(t_throws(format($q$insert into a09.payment_proposal(organization_id,invoice_id,amount) values (%L,%L,10)$q$, org, '00000000-0000-4000-8000-0000000001a2')) is not null, 'no direct insert');
 perform t_ok(t_throws(format('select a09.propose_payment(%L,%s)', '00000000-0000-4000-8000-0000000001a2', 500.01)) is not null, 'more than outstanding rejected');
 perform t_ok(t_throws(format('select a09.propose_payment(%L,%s)', '00000000-0000-4000-8000-0000000001a2', 0)) is not null, 'zero rejected');
 perform t_ok(t_throws(format('select a09.propose_payment(%L,%s)', '00000000-0000-4000-8000-0000000001a2', -5)) is not null, 'negative rejected');
 perform t_ok(t_throws(format('select a09.propose_payment(%L,%s)', '00000000-0000-4000-8000-0000000001a8', 10)) is not null, 'void invoice rejected');
 perform t_ok(t_throws(format('select a09.propose_payment(%L,%s)', '00000000-0000-4000-8000-0000000001b1', 10)) is not null, 'other org invoice rejected');
 perform t_ok(t_throws(format('select a09.propose_payment(%L,%s)', '00000000-0000-4000-8000-0000000001a5', 300.01)) is not null, 'partly paid invoice: more than remaining rejected');
 pid := a09.propose_payment('00000000-0000-4000-8000-0000000001a2', 500);
 perform t_ok((select status from a09.payment_proposal where id = pid) = 'proposed' and (select created_by from a09.payment_proposal where id = pid) = '00000000-0000-4000-8000-0000000000c1', 'proposal recorded as proposed by the session user');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c2');
do $$ begin
 perform t_ok(t_throws(format('select * from a09.ar_aging(%L,%L)', '00000000-0000-4000-8000-0000000000a1', '2026-06-30')) is not null, 'non-member cannot run the report for A');
 perform t_ok(t_count('select 1 from a09.ar_aging(''00000000-0000-4000-8000-0000000000b2'',''2026-06-30'')') = 1, 'member sees own org (1 customer)');
 perform t_ok(t_count('select 1 from a09.payment_proposal') = 0, 'other org sees no proposals');
 perform t_ok(t_throws(format('select a09.propose_payment(%L,%s)', '00000000-0000-4000-8000-0000000001a3', 10)) is not null, 'other org cannot propose');
end $$;
select t_su();
do $$ begin
 perform t_ok(t_throws($q$insert into a09.payment_proposal(organization_id,invoice_id,amount,status) values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000001a2',1,'executed')$q$) is not null, 'no executed status can exist');
 perform t_ok(t_throws($q$insert into a09.payment_proposal(organization_id,invoice_id,amount,status) values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000001a2',1,'paid')$q$) is not null, 'no paid status can exist');
end $$;
select t_act(null);
do $$ begin perform t_ok(t_throws(format('select * from a09.ar_aging(%L,%L)', '00000000-0000-4000-8000-0000000000a1', '2026-06-30')) is not null, 'no session cannot run the report'); end $$;
rollback;
