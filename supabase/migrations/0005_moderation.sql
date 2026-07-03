-- Lightweight moderation flag surface. Automated triggers or Edge Functions can
-- write to this table when they suspect a policy violation.

create table public.moderation_flags (
    id uuid primary key default gen_random_uuid(),
    entity_table text not null check (entity_table in ('essays', 'user_scholarship_state', 'profiles', 'attachments')),
    entity_id text not null,
    user_id uuid references auth.users(id) on delete cascade,
    reason text not null,
    detector text not null default 'auto',
    resolved boolean not null default false,
    resolved_at timestamptz,
    created_at timestamptz not null default now()
);

create index moderation_flags_open_idx
    on public.moderation_flags (created_at)
    where resolved = false;

alter table public.moderation_flags enable row level security;

-- Users can see their own flags but only service_role can insert/update.
create policy "moderation_flags self read"
    on public.moderation_flags for select
    using (auth.uid() = user_id);

-- Simple keyword blocklist for essays. Real production systems would use a
-- managed content moderation service (Perspective API, Azure Content Safety,
-- OpenAI moderation). For MVP we flag obvious slurs and violent threats to
-- satisfy Apple's minimum bar.

create or replace function public.tg_moderate_essay()
returns trigger
language plpgsql
as $$
declare
    v_flag_reason text;
begin
    if new.body ~* '(kill\s+yourself|kys\b|\bfaggot\b|\bn(?:i|1)gg[e3]r\b|\bfaggot\b)' then
        v_flag_reason := 'automated: prohibited language detected';
    end if;

    if v_flag_reason is not null then
        insert into public.moderation_flags
            (entity_table, entity_id, user_id, reason)
        values
            ('essays', new.id::text, new.user_id, v_flag_reason);
        -- Optional: null out the body so the user has to edit before we retain it.
        new.body := '[content pending review]';
    end if;

    return new;
end;
$$;

create trigger essays_moderation
    before insert or update of body on public.essays
    for each row execute function public.tg_moderate_essay();

-- Simple per-user rate limits: prevent an authenticated user from creating
-- more than 30 essay rows in a 5-minute window. Enforced with a check-only
-- policy that runs a COUNT() before allowing insert.
create or replace function public.can_create_essay()
returns boolean
language sql
security invoker
stable
as $$
    select coalesce((
        select count(*) < 30
        from public.essays
        where user_id = auth.uid()
          and created_at > now() - interval '5 minutes'
    ), true)
$$;

-- Layer the rate limit on top of the existing self policy by attaching a
-- restrictive policy. Postgres combines restrictive + permissive with AND.
create policy "essays self insert rate limit"
    on public.essays as restrictive
    for insert
    with check (auth.uid() = user_id and public.can_create_essay());
