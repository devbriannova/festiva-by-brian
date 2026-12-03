begin;
create view public.customer_summary as select p.*,
(select count(*) from orders o where o.user_id=p.id and o.status='paid') total_purchases,
(select coalesce(sum(total),0) from orders o where o.user_id=p.id and o.status='paid') total_spending,
(select max(created_at) from orders o where o.user_id=p.id) last_order
from profiles p;
revoke all on customer_summary from public,anon,authenticated;
grant select on customer_summary to service_role;
commit;