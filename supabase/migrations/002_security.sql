begin;
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public as $$select exists(select 1 from user_roles where user_id=auth.uid() and role in ('founder','admin'))$$;
revoke all on function public.is_admin() from public;grant execute on function public.is_admin() to authenticated;
-- The browser never writes commerce or administrative records directly.
do $$declare t text;begin for t in select tablename from pg_tables where schemaname='public' loop execute format('alter table public.%I enable row level security',t);execute format('revoke all on public.%I from anon, authenticated',t);end loop;end$$;
grant select on categories,products,product_previews,site_settings,reviews to anon,authenticated;
create policy public_categories on categories for select using(visible=true);
create policy public_products on products for select using(status='published');
create policy public_previews on product_previews for select using(exists(select 1 from products where id=product_id and status='published'));
create policy public_settings on site_settings for select using(public=true);
create policy public_reviews on reviews for select using(approved=true);
grant select on profiles,user_roles,orders,order_items,payments,downloads,download_logs,customizations,wishlists,notifications,support_tickets,support_messages to authenticated;
create policy own_profile on profiles for select to authenticated using(id=auth.uid());
create policy own_roles on user_roles for select to authenticated using(user_id=auth.uid());
create policy own_orders on orders for select to authenticated using(user_id=auth.uid());
create policy own_items on order_items for select to authenticated using(exists(select 1 from orders where id=order_id and user_id=auth.uid()));
-- Avoid exposing raw provider payloads and storage paths. API projects safe fields.
revoke select on payments from authenticated;
create policy own_downloads on downloads for select to authenticated using(user_id=auth.uid());
create policy own_download_logs on download_logs for select to authenticated using(user_id=auth.uid());
create policy own_customizations on customizations for select to authenticated using(user_id=auth.uid());
create policy own_wishlists on wishlists for select to authenticated using(user_id=auth.uid());
create policy own_notifications on notifications for select to authenticated using(user_id=auth.uid());
create policy own_tickets on support_tickets for select to authenticated using(user_id=auth.uid());
create policy own_messages on support_messages for select to authenticated using(exists(select 1 from support_tickets where id=ticket_id and user_id=auth.uid()));
-- Storage: uploaded digital products, avatars and accounting documents are private.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
('digital-products','digital-products',false,52428800,array['application/pdf','application/zip','application/x-zip-compressed','text/plain','text/html','text/css','text/javascript','application/json','image/png','image/jpeg','image/webp']),
('previews','previews',true,5242880,array['image/png','image/jpeg','image/webp']),
('customer-images','customer-images',false,5242880,array['image/png','image/jpeg','image/webp']),
('financial-documents','financial-documents',false,10485760,array['application/pdf','image/png','image/jpeg']) on conflict(id) do nothing;
-- No browser upload policy. Authenticated, validated API performs writes.
create policy public_preview_storage on storage.objects for select using(bucket_id='previews');
commit;
