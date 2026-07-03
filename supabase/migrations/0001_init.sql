-- Velociraptor initial schema
-- Extensions
create extension if not exists "uuid-ossp";
create extension if not exists pgcrypto;
create extension if not exists vector;

-- =====================================================================
-- Enum types
-- =====================================================================
create type public.degree_level as enum (
    'high_school',
    'associate',
    'bachelor',
    'master',
    'doctorate',
    'professional',
    'certificate',
    'other'
);

create type public.gender as enum (
    'female',
    'male',
    'nonbinary',
    'other',
    'prefer_not_to_say'
);

create type public.income_bracket as enum (
    'under_25k',
    '25k_50k',
    '50k_75k',
    '75k_100k',
    '100k_150k',
    '150k_plus',
    'prefer_not_to_say'
);

create type public.scholarship_source as enum (
    'manual',
    'scraped',
    'api'
);

create type public.criterion_type as enum (
    'min_gpa',
    'max_household_income',
    'allowed_states',
    'allowed_degree_levels',
    'allowed_degree_fields',
    'allowed_genders',
    'allowed_ethnicities',
    'required_sports',
    'required_extracurriculars',
    'first_gen_only',
    'veteran_only',
    'disability_only',
    'min_age',
    'max_age'
);

-- =====================================================================
-- profiles: 1 row per auth user, extends auth.users
-- =====================================================================
create table public.profiles (
    id uuid primary key references auth.users(id) on delete cascade,
    first_name text,
    last_name text,
    city text,
    state text check (state is null or char_length(state) = 2),
    birth_date date,
    gender public.gender,
    ethnicities jsonb not null default '[]'::jsonb,
    degree_level public.degree_level,
    degree_field text,
    school text,
    gpa numeric(3, 2) check (gpa is null or (gpa >= 0 and gpa <= 5.0)),
    household_income_bracket public.income_bracket,
    sports jsonb not null default '[]'::jsonb,
    extracurriculars jsonb not null default '[]'::jsonb,
    first_gen_college boolean not null default false,
    veteran_status boolean not null default false,
    disability_status boolean not null default false,
    notes text,
    onboarded_at timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

comment on table public.profiles is 'Per-user student profile used for scholarship matching.';

-- =====================================================================
-- scholarships
-- =====================================================================
create table public.scholarships (
    id uuid primary key default gen_random_uuid(),
    name text not null,
    provider text,
    description text,
    amount_min numeric(10, 2),
    amount_max numeric(10, 2),
    deadline date,
    application_url text not null,
    source public.scholarship_source not null default 'manual',
    source_ref text,
    active boolean not null default true,
    embedding vector(1536),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint scholarships_amount_ck check (
        amount_min is null or amount_max is null or amount_max >= amount_min
    ),
    unique (application_url)
);

create index scholarships_active_deadline_idx
    on public.scholarships (active, deadline)
    where active = true;

create index scholarships_provider_idx on public.scholarships (provider);

-- =====================================================================
-- scholarship_criteria: normalized filters used by matcher
-- =====================================================================
create table public.scholarship_criteria (
    id uuid primary key default gen_random_uuid(),
    scholarship_id uuid not null references public.scholarships(id) on delete cascade,
    criterion_type public.criterion_type not null,
    criterion_value jsonb not null,
    created_at timestamptz not null default now()
);

create index scholarship_criteria_sid_idx
    on public.scholarship_criteria (scholarship_id);

create index scholarship_criteria_type_idx
    on public.scholarship_criteria (criterion_type);

-- =====================================================================
-- user_scholarship_state: viewed / submitted / favorited
-- =====================================================================
create table public.user_scholarship_state (
    user_id uuid not null references auth.users(id) on delete cascade,
    scholarship_id uuid not null references public.scholarships(id) on delete cascade,
    viewed_at timestamptz,
    submitted_at timestamptz,
    favorited_at timestamptz,
    notes text,
    updated_at timestamptz not null default now(),
    primary key (user_id, scholarship_id)
);

create index user_scholarship_favorited_idx
    on public.user_scholarship_state (user_id, favorited_at)
    where favorited_at is not null;

create index user_scholarship_submitted_idx
    on public.user_scholarship_state (user_id, submitted_at)
    where submitted_at is not null;

-- =====================================================================
-- essays
-- =====================================================================
create table public.essays (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users(id) on delete cascade,
    title text not null,
    prompt text,
    body text not null default '',
    word_count integer not null default 0,
    tags jsonb not null default '[]'::jsonb,
    updated_at timestamptz not null default now(),
    created_at timestamptz not null default now()
);

create index essays_user_updated_idx on public.essays (user_id, updated_at desc);

-- =====================================================================
-- application_answers: reusable snippets like "Why this school?"
-- =====================================================================
create table public.application_answers (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users(id) on delete cascade,
    question_key text not null,
    answer_text text not null,
    updated_at timestamptz not null default now(),
    created_at timestamptz not null default now(),
    unique (user_id, question_key)
);

-- =====================================================================
-- attachments: file metadata; actual files live in Supabase Storage
-- =====================================================================
create table public.attachments (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users(id) on delete cascade,
    storage_bucket text not null,
    storage_path text not null,
    filename text not null,
    mime_type text not null,
    size_bytes bigint not null,
    kind text not null,
    created_at timestamptz not null default now(),
    unique (storage_bucket, storage_path)
);

create index attachments_user_idx on public.attachments (user_id, created_at desc);

-- =====================================================================
-- scholarship_sources: scraper configuration
-- =====================================================================
create table public.scholarship_sources (
    id uuid primary key default gen_random_uuid(),
    slug text not null unique,
    name text not null,
    base_url text not null,
    robots_allowed boolean not null default false,
    license text,
    last_crawled_at timestamptz,
    enabled boolean not null default false,
    notes text,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

-- =====================================================================
-- Triggers for updated_at
-- =====================================================================
create or replace function public.tg_set_updated_at()
returns trigger
language plpgsql
as $$
begin
    new.updated_at := now();
    return new;
end;
$$;

create trigger profiles_set_updated_at
    before update on public.profiles
    for each row execute function public.tg_set_updated_at();

create trigger scholarships_set_updated_at
    before update on public.scholarships
    for each row execute function public.tg_set_updated_at();

create trigger user_scholarship_state_set_updated_at
    before update on public.user_scholarship_state
    for each row execute function public.tg_set_updated_at();

create trigger essays_set_updated_at
    before update on public.essays
    for each row execute function public.tg_set_updated_at();

create trigger application_answers_set_updated_at
    before update on public.application_answers
    for each row execute function public.tg_set_updated_at();

create trigger scholarship_sources_set_updated_at
    before update on public.scholarship_sources
    for each row execute function public.tg_set_updated_at();

-- Auto-recompute essay word_count on write
create or replace function public.tg_essay_word_count()
returns trigger
language plpgsql
as $$
begin
    new.word_count := coalesce(array_length(
        regexp_split_to_array(trim(new.body), '\s+'), 1
    ), 0);
    if trim(new.body) = '' then
        new.word_count := 0;
    end if;
    return new;
end;
$$;

create trigger essays_word_count
    before insert or update of body on public.essays
    for each row execute function public.tg_essay_word_count();

-- =====================================================================
-- Auto-create profile row on auth.users insert
-- =====================================================================
create or replace function public.tg_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
    insert into public.profiles (id)
    values (new.id)
    on conflict (id) do nothing;
    return new;
end;
$$;

create trigger on_auth_user_created
    after insert on auth.users
    for each row execute function public.tg_handle_new_user();

-- =====================================================================
-- Row Level Security
-- =====================================================================
alter table public.profiles                enable row level security;
alter table public.scholarships            enable row level security;
alter table public.scholarship_criteria    enable row level security;
alter table public.user_scholarship_state  enable row level security;
alter table public.essays                  enable row level security;
alter table public.application_answers     enable row level security;
alter table public.attachments             enable row level security;
alter table public.scholarship_sources     enable row level security;

-- profiles: user can read/update own row only
create policy "profiles self select"
    on public.profiles for select
    using (auth.uid() = id);

create policy "profiles self update"
    on public.profiles for update
    using (auth.uid() = id)
    with check (auth.uid() = id);

create policy "profiles self insert"
    on public.profiles for insert
    with check (auth.uid() = id);

-- scholarships: readable by any authenticated user; no writes from clients
create policy "scholarships auth read"
    on public.scholarships for select
    to authenticated
    using (active = true);

-- scholarship_criteria: same policy
create policy "scholarship criteria auth read"
    on public.scholarship_criteria for select
    to authenticated
    using (true);

-- user_scholarship_state: only owner
create policy "user_scholarship_state self all"
    on public.user_scholarship_state for all
    using (auth.uid() = user_id)
    with check (auth.uid() = user_id);

-- essays: only owner
create policy "essays self all"
    on public.essays for all
    using (auth.uid() = user_id)
    with check (auth.uid() = user_id);

-- application_answers: only owner
create policy "application_answers self all"
    on public.application_answers for all
    using (auth.uid() = user_id)
    with check (auth.uid() = user_id);

-- attachments: only owner
create policy "attachments self all"
    on public.attachments for all
    using (auth.uid() = user_id)
    with check (auth.uid() = user_id);

-- scholarship_sources: no client access. Only service_role can read/write.
-- (no policies = deny all when RLS is on and role isn't service_role)
