begin;
create or replace function public.claim_payment(p_order uuid,p_user uuid) returns boolean language plpgsql security definer set search_path=public as $$declare o orders;p payments;begin
select * into o from orders where id=p_order and user_id=p_user for update;
if not found or o.status<>'pending' or o.expires_at<now() then raise exception 'Order not payable or quote expired';end if;
select * into p from payments where order_id=o.id for update;
if p.status<>'initiating' or p.checkout_request_id is not null then return false;end if;
update payments set status='unknown' where id=p.id;return true;end$$;
revoke all on function public.claim_payment(uuid,uuid) from public,anon,authenticated;
grant execute on function public.claim_payment(uuid,uuid) to service_role;
commit;