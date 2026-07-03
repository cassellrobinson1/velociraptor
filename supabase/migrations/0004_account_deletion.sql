-- Account deletion flow. Apple requires an in-app account deletion path.
-- We do a soft delete first (mark for deletion), then a background job or the
-- Supabase admin deletes the auth.users row after a grace period.

create table public.account_deletion_requests (
    user_id uuid primary key references auth.users(id) on delete cascade,
    requested_at timestamptz not null default now(),
    reason text,
    completed_at timestamptz
);

alter table public.account_deletion_requests enable row level security;

create policy "account_deletion_requests self all"
    on public.account_deletion_requests for all
    using (auth.uid() = user_id)
    with check (auth.uid() = user_id);

create or replace function public.request_account_deletion()
returns uuid
language plpgsql
security invoker
set search_path = public
as $$
declare
    v_user_id uuid;
begin
    v_user_id := auth.uid();
    if v_user_id is null then
        raise exception 'Not authenticated';
    end if;
    insert into public.account_deletion_requests (user_id)
    values (v_user_id)
    on conflict (user_id) do update
        set requested_at = now(), completed_at = null;
    return v_user_id;
end;
$$;

grant execute on function public.request_account_deletion() to authenticated;
