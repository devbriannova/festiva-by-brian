begin;
create or replace function public.analytics(p_start timestamptz,p_end timestamptz) returns jsonb language plpgsql security definer set search_path=public as $$declare curr jsonb;prev jsonb;charts jsonb;s timestamptz;e timestamptz;pass integer;begin
if p_end<=p_start or p_end-p_start>interval '400 days' then raise exception 'Invalid date range';end if;
for pass in 1..2 loop
s:=case when pass=1 then p_start else p_start-(p_end-p_start) end;e:=case when pass=1 then p_end else p_start end;
select jsonb_build_object(
'gross_sales',coalesce(sum(subtotal) filter(where status in ('paid','refunded')),0),
'revenue',coalesce(sum(total) filter(where status in ('paid','refunded')),0),
'net_sales',coalesce(sum(total) filter(where status='paid'),0),
'discounts',coalesce(sum(discount) filter(where status in ('paid','refunded')),0),
'total_orders',count(*),'paid_orders',count(*) filter(where status='paid'),
'pending_payments',count(*) filter(where status='pending'),'failed_payments',count(*) filter(where status='failed'),
'average_order_value',coalesce(avg(total) filter(where status='paid'),0),
'refund_total',coalesce(sum(total) filter(where status='refunded'),0)) into curr from orders where created_at>=s and created_at<e;
curr:=curr||jsonb_build_object('total_customers',(select count(*) from profiles where created_at<e),'new_customers',(select count(*) from profiles where created_at>=s and created_at<e),'total_products',(select count(*) from products where created_at<e),'published_products',(select count(*) from products where status='published' and created_at<e),'total_downloads',(select count(*) from download_logs where created_at>=s and created_at<e),'expenses',(select coalesce(sum(amount),0) from expenses where status='posted' and transaction_date>=s::date and transaction_date<e::date),'visits',(select count(distinct session_id) from analytics_events where event='visit' and created_at>=s and created_at<e));
curr:=curr||jsonb_build_object('contribution_margin',(curr->>'net_sales')::numeric-(curr->>'expenses')::numeric,'conversion_rate',case when (curr->>'visits')::numeric=0 then 0 else 100*(curr->>'paid_orders')::numeric/(curr->>'visits')::numeric end);
if pass=1 then prev:=curr;end if;
end loop;
-- prev now holds current period, curr holds previous period.
select jsonb_build_object(
'revenue',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select d::date::text label,coalesce(sum(o.total) filter(where o.status in ('paid','refunded')),0) value from generate_series(p_start::date,(p_end-interval '1 second')::date,'1 day') d left join orders o on o.created_at::date=d::date group by d order by d) x),
'orders',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select created_at::date::text label,count(*) value from orders where created_at>=p_start and created_at<p_end group by 1 order by 1)x),
'registrations',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select created_at::date::text label,count(*) value from profiles where created_at>=p_start and created_at<p_end group by 1 order by 1)x),
'payments',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select status label,count(*) value from payments where created_at>=p_start and created_at<p_end group by status)x),
'products',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select i.name label,sum(i.unit_price) value from order_items i join orders o on o.id=i.order_id where o.status='paid' and o.created_at>=p_start and o.created_at<p_end group by i.product_id,i.name order by value desc limit 10)x),
'categories',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select coalesce(c.name,'Uncategorized') label,sum(i.unit_price*(1-o.discount/nullif(o.subtotal,0))) value from order_items i join orders o on o.id=i.order_id join products p on p.id=i.product_id left join categories c on c.id=p.category_id where o.status='paid' and o.created_at>=p_start and o.created_at<p_end group by c.name)x),
'spending',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select case when total<500 then 'Under 500' when total<2000 then '500–1,999' when total<5000 then '2,000–4,999' else '5,000+' end label,count(*) value from(select sum(total) total from orders where status='paid' and created_at>=p_start and created_at<p_end group by user_id)t group by 1)x),
'downloads',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select created_at::date::text label,count(*) value from download_logs where created_at>=p_start and created_at<p_end group by 1 order by 1)x),
'coupons',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select c.code label,count(*) value from coupon_redemptions r join coupons c on c.id=r.coupon_id where r.created_at>=p_start and r.created_at<p_end group by c.code)x),
'refunds',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select transaction_date::text label,sum(amount) value from financial_records where category='refund' and transaction_date>=p_start::date and transaction_date<p_end::date group by 1 order by 1)x),
'funnel',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select event label,count(distinct session_id) value from analytics_events where created_at>=p_start and created_at<p_end group by event)x),
'aov',(select coalesce(jsonb_agg(x),'[]'::jsonb) from(select created_at::date::text label,avg(total) value from orders where status='paid' and created_at>=p_start and created_at<p_end group by 1 order by 1)x)
) into charts;
return jsonb_build_object('current',prev,'previous',curr,'charts',charts,'start',p_start,'end',p_end);
end$$;
revoke all on function public.analytics(timestamptz,timestamptz) from public,anon,authenticated;
grant execute on function public.analytics(timestamptz,timestamptz) to service_role;
-- Audit database changes, including changes made outside the dashboard.
create or replace function public.audit_change() returns trigger language plpgsql security definer set search_path=public as $$begin
insert into admin_audit_logs(actor_id,action,table_name,record_id,details) values(auth.uid(),tg_op,tg_table_name,coalesce(to_jsonb(new)->>'id',to_jsonb(old)->>'id'),jsonb_build_object('before',case when tg_op='INSERT' then null else to_jsonb(old) end,'after',case when tg_op='DELETE' then null else to_jsonb(new) end));
return coalesce(new,old);end$$;
do $$declare t text;begin foreach t in array array['products','categories','product_files','coupons','expenses','site_settings','marketing_campaigns','user_roles'] loop execute format('create trigger audit_%I after insert or update or delete on public.%I for each row execute function public.audit_change()',t,t);end loop;end$$;
commit;