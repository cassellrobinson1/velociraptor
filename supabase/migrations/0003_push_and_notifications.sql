-- Push notification plumbing.
-- device_tokens holds APNs tokens per user; the Edge Function reads from here.
-- notifications_queue lets any trigger (new match, upcoming deadline) enqueue a job.

create table public.device_tokens (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users(id) on delete cascade,
    apns_token text not null,
    environment text not null default 'sandbox' check (environment in ('sandbox', 'production')),
    device_model text,
    app_version text,
    last_seen_at timestamptz not null default now(),
    created_at timestamptz not null default now(),
    unique (user_id, apns_token)
);

create index device_tokens_user_idx on public.device_tokens (user_id);

alter table public.device_tokens enable row level security;

create policy "device_tokens self all"
    on public.device_tokens for all
    using (auth.uid() = user_id)
    with check (auth.uid() = user_id);

-- Notifications queue: state machine
--   pending -> sending -> sent | failed
create type public.notification_kind as enum ('new_match', 'deadline_reminder', 'weekly_digest', 'system');
create type public.notification_state as enum ('pending', 'sending', 'sent', 'failed');

create table public.notifications_queue (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users(id) on delete cascade,
    kind public.notification_kind not null,
    title text not null,
    body text not null,
    payload jsonb not null default '{}'::jsonb,
    scheduled_for timestamptz not null default now(),
    state public.notification_state not null default 'pending',
    attempts integer not null default 0,
    last_error text,
    sent_at timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create index notifications_pending_idx
    on public.notifications_queue (scheduled_for)
    where state = 'pending';

alter table public.notifications_queue enable row level security;

-- Users can read their own delivered notifications (for an inbox screen later).
create policy "notifications_queue self read"
    on public.notifications_queue for select
    using (auth.uid() = user_id);

-- No client writes; the Edge Function uses service_role.
create trigger notifications_queue_set_updated_at
    before update on public.notifications_queue
    for each row execute function public.tg_set_updated_at();

-- Helper to enqueue a deadline reminder 7 days out for every favorited scholarship.
create or replace function public.enqueue_deadline_reminders()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
    v_inserted integer := 0;
begin
    with candidate as (
        select uss.user_id,
               s.id       as scholarship_id,
               s.name,
               s.deadline
        from public.user_scholarship_state uss
        join public.scholarships s on s.id = uss.scholarship_id
        where uss.favorited_at is not null
          and uss.submitted_at is null
          and s.deadline is not null
          and s.deadline >= current_date
          and s.deadline <= current_date + interval '7 days'
    ),
    ins as (
        insert into public.notifications_queue
            (user_id, kind, title, body, payload)
        select
            c.user_id,
            'deadline_reminder',
            'Deadline approaching',
            c.name || ' is due on ' || to_char(c.deadline, 'FMMonth FMDD') || '.',
            jsonb_build_object('scholarship_id', c.scholarship_id)
        from candidate c
        where not exists (
            select 1 from public.notifications_queue q
            where q.user_id = c.user_id
              and q.kind = 'deadline_reminder'
              and q.payload ->> 'scholarship_id' = c.scholarship_id::text
              and q.created_at >= current_date - interval '3 days'
        )
        returning 1
    )
    select count(*)::integer into v_inserted from ins;

    return v_inserted;
end;
$$;

grant execute on function public.enqueue_deadline_reminders() to service_role;

-- Weekly new-match digest hook (Edge Function calls this once per week per user).
create or replace function public.enqueue_new_match_digest(p_user_id uuid)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
    v_count integer := 0;
begin
    select count(*) into v_count
    from public.match_scholarships(p_user_id, 100) m
    where not exists (
        select 1 from public.user_scholarship_state uss
        where uss.user_id = p_user_id and uss.scholarship_id = m.id
    );

    if v_count = 0 then
        return 0;
    end if;

    insert into public.notifications_queue (user_id, kind, title, body, payload)
    values (
        p_user_id,
        'weekly_digest',
        'New scholarship matches',
        v_count || ' new scholarships match your profile this week.',
        jsonb_build_object('count', v_count)
    );

    return v_count;
end;
$$;

grant execute on function public.enqueue_new_match_digest(uuid) to service_role;
