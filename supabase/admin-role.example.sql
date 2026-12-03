-- Run only in trusted Supabase SQL Editor after registering/confirming your real founder account.
-- Replace the UUID; there are no default admin credentials.
insert into public.user_roles(user_id,role) values('REPLACE_WITH_AUTH_USER_UUID'::uuid,'founder') on conflict(user_id) do update set role=excluded.role;
