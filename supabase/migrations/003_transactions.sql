begin;
create or replace function public.rate_limit(p_key text,p_max integer,p_seconds integer) returns boolean language plpgsql security definer set search_path=public as $$declare r api_rate_limits;begin insert into api_rate_limits(key) values(p_key) on conflict(key) do update set hits=case when api_rate_limits.window_start<now()-make_interval(secs=>p_seconds) then 1 else api_rate_limits.hits+1 end,window_start=case when api_rate_limits.window_start<now()-make_interval(secs=>p_seconds) then now() else api_rate_limits.window_start end returning * into r;return r.hits<=p_max;end$$;
create or replace function public.create_checkout(p_user uuid,p_products uuid[],p_phone text,p_coupon text,p_key uuid,p_campaign uuid default null) returns orders language plpgsql security definer set search_path=public as $$
declare o orders;p products;c coupons;s numeric:=0;eligible numeric:=0;d numeric:=0;cnt integer:=0;uses integer;mine integer;
begin
 select * into o from orders where user_id=p_user and request_key=p_key;if found then return o;end if;
 if cardinality(p_products)<1 or cardinality(p_products)>30 then raise exception 'Invalid cart';end if;
 if p_phone !~ '^254[17][0-9]{8}$' then raise exception 'Invalid phone';end if;
 if not exists(select 1 from profiles where id=p_user and status='active') then raise exception 'Account unavailable';end if;
 if nullif(p_coupon,'') is not null then select * into c from coupons where code=upper(p_coupon) for update;if not found or not c.active or c.starts_at>now() or(c.expires_at is not null and c.expires_at<now()) then raise exception 'Coupon unavailable';end if;end if;
 for p in select * from products where id=any(p_products) order by id for update loop
 if p.status<>'published' or p.stock=0 or not exists(select 1 from product_files where product_id=p.id and active=true) then raise exception 'Product unavailable';end if;
 cnt:=cnt+1;s:=s+coalesce(p.sale_price,p.price);
 if c.id is not null and(cardinality(c.eligible_products)=0 or p.id=any(c.eligible_products)) and(cardinality(c.eligible_categories)=0 or p.category_id=any(c.eligible_categories)) then eligible:=eligible+coalesce(p.sale_price,p.price);end if;
 end loop;
 if cnt<>cardinality(p_products) then raise exception 'Invalid products';end if;
 if c.id is not null then
 if s<c.minimum_amount or eligible=0 then raise exception 'Coupon not applicable';end if;
 select count(*),count(*) filter(where user_id=p_user) into uses,mine from orders where coupon_id=c.id and status in ('paid','pending');
 if(c.max_uses is not null and uses>=c.max_uses) or mine>=c.per_customer_limit then raise exception 'Coupon use limit reached';end if;
 d:=least(s-1,floor(case when c.kind='percent' then eligible*c.value/100 else least(c.value,eligible) end));
 end if;
 if p_campaign is not null and not exists(select 1 from marketing_campaigns where id=p_campaign and active and(starts_at is null or starts_at<=now()) and(ends_at is null or ends_at>=now())) then p_campaign:=null;end if;
 insert into orders(user_id,subtotal,discount,total,phone,coupon_id,request_key,campaign_id) values(p_user,s,d,s-d,p_phone,c.id,p_key,p_campaign) returning * into o;
 insert into order_items(order_id,product_id,name,unit_price,license) select o.id,id,name,coalesce(sale_price,price),license from products where id=any(p_products);
 -- Reserve limited stock for pending orders; release on confirmed failure or explicit expiry cancellation.
 update products set stock=stock-1 where id=any(p_products) and stock is not null;
 insert into payments(order_id,amount) values(o.id,o.total);
 return o;
end$$;
create or replace function public.settle_payment(p_payment uuid,p_code text,p_response jsonb) returns text language plpgsql security definer set search_path=public as $$declare pay payments;o orders;begin
 select * into pay from payments where id=p_payment;if not found then raise exception 'Payment not found';end if;
 select * into o from orders where id=pay.order_id for update;
 select * into pay from payments where id=p_payment for update;
 if pay.status='paid' then return 'paid';end if;
 if o.status in ('cancelled','refunded') then raise exception 'Manual reconciliation required';end if;
 insert into payment_events(payment_id,event_key,source,payload) values(pay.id,'query:'||pay.id||':'||p_code,'daraja-query',p_response) on conflict(event_key) do nothing;
 if p_code='0' then
 update payments set status='paid',result_code=p_code,verified_response=p_response,verified_at=now() where id=pay.id;
 -- A delayed success following an earlier failure must reacquire stock under row locks.
 if o.status='failed' then perform 1 from products where id in(select product_id from order_items where order_id=o.id) order by id for update;update products set stock=greatest(0,stock-1) where stock is not null and id in(select product_id from order_items where order_id=o.id);end if;
 update orders set status='paid',paid_at=now() where id=o.id;
 insert into downloads(user_id,product_id,order_id) select o.user_id,product_id,o.id from order_items where order_id=o.id on conflict do nothing;
 if o.coupon_id is not null then insert into coupon_redemptions(coupon_id,order_id,user_id,amount) values(o.coupon_id,o.id,o.user_id,o.discount) on conflict do nothing;end if;
 insert into financial_records(reference,category,description,amount,order_id,payment_reference) values('SALE-'||o.reference,'sale','Verified digital order',o.total,o.id,pay.checkout_request_id) on conflict(reference) do nothing;
 insert into notifications(user_id,title,body) values(o.user_id,'Your FESTIVA library is ready','Payment verified for '||o.reference);
 insert into email_jobs(order_id,user_id,kind) values(o.id,o.user_id,'receipt') on conflict do nothing;
 insert into analytics_events(event,session_id,user_id) values('purchase',gen_random_uuid(),o.user_id);
 return 'paid';
 elsif p_code in ('1032','1037','1','2001','1019','1025') then
 update payments set status='failed',result_code=p_code,verified_response=p_response,verified_at=now() where id=pay.id;
 if o.status='pending' then update products set stock=stock+1 where stock is not null and id in(select product_id from order_items where order_id=o.id);end if;
 update orders set status='failed' where id=o.id;return 'failed';
 else update payments set status='unknown',result_code=p_code where id=pay.id;return 'pending';end if;
end$$;
create or replace function public.reserve_download(p_user uuid,p_download uuid,p_file uuid) returns text language plpgsql security definer set search_path=public as $$declare d downloads;f product_files;begin
 select * into d from downloads where id=p_download and user_id=p_user for update;
 if not found or d.revoked or(d.download_limit is not null and d.download_count>=d.download_limit) or not exists(select 1 from orders where id=d.order_id and status='paid') then raise exception 'Download unavailable';end if;
 select * into f from product_files where id=p_file and product_id=d.product_id;
 if not found then raise exception 'File not found';end if;
 update downloads set download_count=download_count+1 where id=d.id;
 insert into download_logs(download_id,user_id,file_id) values(d.id,p_user,f.id);
 return f.path;end$$;
create or replace function public.record_refund(p_order uuid,p_actor uuid,p_reference text,p_amount numeric,p_description text) returns void language plpgsql security definer set search_path=public as $$declare o orders;begin
 select * into o from orders where id=p_order for update;
 if o.status<>'paid' or p_amount<>o.total then raise exception 'Only full verified external refunds supported';end if;
 update orders set status='refunded' where id=o.id;update downloads set revoked=true where order_id=o.id;
 insert into financial_records(reference,category,description,amount,order_id,payment_reference,created_by) values('REFUND-'||p_reference,'refund',p_description,p_amount,o.id,p_reference,p_actor);
 insert into admin_audit_logs(actor_id,action,table_name,record_id,details) values(p_actor,'record_external_refund','orders',o.id::text,jsonb_build_object('reference',p_reference,'amount',p_amount));end$$;
-- API RPCs must never be invoked with the public anon/authenticated keys.
revoke all on function public.rate_limit(text,integer,integer),public.create_checkout(uuid,uuid[],text,text,uuid,uuid),public.settle_payment(uuid,text,jsonb),public.reserve_download(uuid,uuid,uuid),public.record_refund(uuid,uuid,text,numeric,text) from public,anon,authenticated;
grant execute on function public.rate_limit(text,integer,integer),public.create_checkout(uuid,uuid[],text,text,uuid,uuid),public.settle_payment(uuid,text,jsonb),public.reserve_download(uuid,uuid,uuid),public.record_refund(uuid,uuid,text,numeric,text) to service_role;
commit;
