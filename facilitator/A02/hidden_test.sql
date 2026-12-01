insert into a02.organization values ('00000000-0000-4000-8000-0000000000a1'),('00000000-0000-4000-8000-0000000000b2');
insert into a02.legal_entity values ('00000000-0000-4000-8000-000000000e01','00000000-0000-4000-8000-0000000000a1','US','USD'),
  ('00000000-0000-4000-8000-000000000e02','00000000-0000-4000-8000-0000000000a1','IN','INR'),('00000000-0000-4000-8000-000000000e03','00000000-0000-4000-8000-0000000000b2','US','USD');
insert into a02.customer values ('00000000-0000-4000-8000-000000000c01','00000000-0000-4000-8000-0000000000a1','Acme'),('00000000-0000-4000-8000-000000000c02','00000000-0000-4000-8000-0000000000b2','Other');
insert into a02.membership values ('00000000-0000-4000-8000-0000000000a1','00000000-0000-4000-8000-0000000000c1'),('00000000-0000-4000-8000-0000000000b2','00000000-0000-4000-8000-0000000000c2');
select t_act('00000000-0000-4000-8000-0000000000c1');
do $$ declare us uuid := '00000000-0000-4000-8000-000000000e01'; inn uuid := '00000000-0000-4000-8000-000000000e02'; org uuid := '00000000-0000-4000-8000-0000000000a1';
 cu uuid := '00000000-0000-4000-8000-000000000c01'; i1 uuid; i2 uuid; i3 uuid; ii uuid; ie uuid; num text; tot numeric; begin
 -- mismatches rejected
 perform t_ok(t_throws(format($q$insert into a02.invoice(organization_id,legal_entity_id,customer_id,country_code,currency) values (%L,%L,%L,'US','USD')$q$, org, us, '00000000-0000-4000-8000-000000000c02')) is not null, 'customer of another org rejected');
 perform t_ok(t_throws(format($q$insert into a02.invoice(organization_id,legal_entity_id,customer_id,country_code,currency) values (%L,%L,%L,'IN','USD')$q$, org, us, cu)) is not null, 'country must match entity');
 perform t_ok(t_throws(format($q$insert into a02.invoice(organization_id,legal_entity_id,customer_id,country_code,currency) values (%L,%L,%L,'US','INR')$q$, org, us, cu)) is not null, 'currency must match entity');
 perform t_ok(t_throws(format($q$insert into a02.invoice(organization_id,legal_entity_id,customer_id,country_code,currency) values (%L,%L,%L,'US','USD')$q$, org, '00000000-0000-4000-8000-000000000e03', cu)) is not null, 'entity of another org rejected');
 perform t_ok(t_throws(format($q$insert into a02.invoice(organization_id,legal_entity_id,customer_id,country_code,currency,status) values (%L,%L,%L,'US','USD','issued')$q$, org, us, cu)) is not null, 'user cannot create an issued invoice directly');
 insert into a02.invoice(organization_id,legal_entity_id,customer_id,country_code,currency) values (org,us,cu,'US','USD') returning id into i1;
 insert into a02.invoice(organization_id,legal_entity_id,customer_id,country_code,currency) values (org,inn,cu,'IN','INR') returning id into ii;
 perform t_ok(t_throws(format('select a02.issue_invoice(%L)', i1)) is not null, 'no lines -> cannot issue');
 perform t_ok(t_throws(format('select a02.issue_invoice(%L)', ii)) is not null, 'no lines (IN) -> cannot issue');
 insert into a02.invoice_line(invoice_id,description,quantity,unit_price) values (i1,'a',3,19.99),(i1,'b',1.5,10.00);
 perform t_ok((select sum(line_total) from a02.invoice_line where invoice_id=i1) = 74.97, 'line_total computed by the database (59.97 + 15.00)');
 perform t_ok(t_throws(format($q$update a02.invoice set total=1 where id=%L$q$, i1)) is not null, 'user cannot set total directly (draft)');
 num := a02.issue_invoice(i1); perform t_ok(num = 'US-000001', 'first US number: '||num);
 select total into tot from a02.invoice where id=i1; perform t_ok(tot = 74.97 and (select status from a02.invoice where id=i1)='issued', 'total and status set');
 perform t_ok(t_throws(format('select a02.issue_invoice(%L)', i1)) is not null, 'cannot issue twice');
 -- India counts separately; the earlier failed attempt did not use a number
 insert into a02.invoice_line(invoice_id,description,quantity,unit_price) values (ii,'x',1,100);
 perform t_ok(a02.issue_invoice(ii) = 'IN-000001', 'IN counter separate and gapless after a failed attempt');
 insert into a02.invoice(organization_id,legal_entity_id,customer_id,country_code,currency) values (org,us,cu,'US','USD') returning id into i2;
 insert into a02.invoice_line(invoice_id,description,quantity,unit_price) values (i2,'y',2.5,0.33);
 perform t_ok(a02.issue_invoice(i2) = 'US-000002', 'second US number');
 perform t_ok((select total from a02.invoice where id=i2) = 0.83, 'line_total rounds to 2 decimals: 2.5 x 0.33 = 0.825 -> 0.83');
 -- immutability
 perform t_ok(t_throws(format($q$update a02.invoice set customer_id=customer_id where id=%L$q$, i1)) is not null, 'issued header immutable');
 perform t_ok(t_throws(format($q$update a02.invoice set status='draft' where id=%L$q$, i1)) is not null, 'status cannot be set by user');
 perform t_ok(t_throws(format($q$insert into a02.invoice_line(invoice_id,description,quantity,unit_price) values (%L,'late',1,1)$q$, i1)) is not null, 'no new lines on issued');
 perform t_ok(t_throws(format($q$update a02.invoice_line set quantity=9 where invoice_id=%L$q$, i1)) is not null, 'lines immutable after issue');
 perform t_ok(t_throws(format($q$delete from a02.invoice_line where invoice_id=%L$q$, i1)) is not null, 'lines cannot be deleted after issue');
 perform t_ok(t_throws(format($q$delete from a02.invoice where id=%L$q$, i1)) is not null, 'issued invoice cannot be deleted');
 -- draft can be deleted
 insert into a02.invoice(organization_id,legal_entity_id,customer_id,country_code,currency) values (org,us,cu,'US','USD') returning id into i3;
 insert into a02.invoice_line(invoice_id,description,quantity,unit_price) values (i3,'z',1,1);
 perform t_ok(t_throws(format($q$delete from a02.invoice where id=%L$q$, i3)) is null, 'draft with lines can be deleted');
 -- void
 perform t_ok(t_throws(format('select a02.void_invoice(%L)', ii)) is null, 'issued can be voided');
 perform t_ok((select status from a02.invoice where id=ii)='void', 'row remains, status void');
 perform t_ok(t_throws(format('select a02.void_invoice(%L)', ii)) is not null, 'cannot void twice');
 insert into a02.invoice(organization_id,legal_entity_id,customer_id,country_code,currency) values (org,us,cu,'US','USD') returning id into ie;
 perform t_ok(t_throws(format('select a02.void_invoice(%L)', ie)) is not null, 'draft cannot be voided');
 perform t_ok(t_throws(format($q$update a02.invoice set status='draft' where id=%L$q$, ii)) is not null, 'void is final');
end $$;
select t_su(); select t_act('00000000-0000-4000-8000-0000000000c2');
do $$ begin
 perform t_ok(t_count('select 1 from a02.invoice') = 0, 'other organization sees no invoices');
 perform t_ok(t_throws(format('select a02.issue_invoice(%L)', (select id from a02.invoice where number='US-000002'))) is not null, 'other organization cannot issue');
 perform t_ok(t_throws(format('select a02.void_invoice(%L)', (select id from a02.invoice where number='US-000002'))) is not null, 'other organization cannot void');
end $$;
select t_su(); select t_act(null);
do $$ begin perform t_ok(t_count('select 1 from a02.invoice') = 0, 'no session sees nothing'); end $$;
rollback;
