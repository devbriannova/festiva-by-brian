begin;
-- Service-only catalogue view avoids exposing private file paths and supplies real sales/ratings.
create view public.catalog_products as select p.*,coalesce(p.sale_price,p.price) effective_price,c.name category_name,c.slug category_slug,
(select count(*) from order_items i join orders o on o.id=i.order_id where i.product_id=p.id and o.status='paid') sales_count,
(select avg(r.rating) from reviews r where r.product_id=p.id and r.approved) avg_rating
from products p left join categories c on c.id=p.category_id where p.status='published';
revoke all on public.catalog_products from public,anon,authenticated;
grant select on public.catalog_products to service_role;
create or replace function public.expire_quotes() returns integer language plpgsql security definer set search_path=public as $$declare o orders;n integer:=0;begin
-- Only uninitiated quotes can be automatically cancelled. Ambiguous STK requests are NEVER auto-released.
for o in select a.* from orders a join payments p on p.order_id=a.id where a.status='pending' and a.expires_at<now() and p.status='initiating' and p.checkout_request_id is null for update of a skip locked loop
update orders set status='cancelled' where id=o.id;update payments set status='failed',result_code='QUOTE_EXPIRED' where order_id=o.id and status='initiating';
update products set stock=stock+1 where stock is not null and id in(select product_id from order_items where order_id=o.id);n:=n+1;
end loop;
delete from api_rate_limits where window_start<now()-interval '7 days';return n;end$$;
revoke all on function public.expire_quotes() from public,anon,authenticated;
grant execute on function public.expire_quotes() to service_role;
grant all on all tables in schema public to service_role;
grant usage,select on all sequences in schema public to service_role;
commit;