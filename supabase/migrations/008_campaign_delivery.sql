begin;
create table public.campaign_deliveries(id uuid primary key default gen_random_uuid(),campaign_id uuid not null references marketing_campaigns on delete restrict,subscriber_id uuid not null references newsletter_subscribers on delete restrict,status text not null default 'pending' check(status in ('pending','sent','failed')),provider_id text,sent_at timestamptz,created_at timestamptz default now(),unique(campaign_id,subscriber_id));
alter table campaign_deliveries enable row level security;
revoke all on campaign_deliveries from public,anon,authenticated;
grant all on campaign_deliveries to service_role;
create index campaign_delivery_status on campaign_deliveries(campaign_id,status);
commit;