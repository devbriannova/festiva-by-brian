begin;
alter table public.payments add column next_check_at timestamptz not null default now();
create index payment_reconcile_queue on payments(status,next_check_at) where checkout_request_id is not null;
commit;