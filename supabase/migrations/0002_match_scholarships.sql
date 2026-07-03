-- Personalized scholarship matcher.
-- Returns scholarships ranked by how well they fit the given user's profile.
-- A scholarship passes only if ALL of its hard criteria are satisfied.

create or replace function public.match_scholarships(
    p_user_id uuid default auth.uid(),
    p_limit integer default 100
)
returns table (
    id uuid,
    name text,
    provider text,
    description text,
    amount_min numeric,
    amount_max numeric,
    deadline date,
    application_url text,
    match_score integer,
    viewed_at timestamptz,
    submitted_at timestamptz,
    favorited_at timestamptz
)
language plpgsql
security invoker
set search_path = public
as $$
declare
    v_profile public.profiles%rowtype;
begin
    if p_user_id is null then
        raise exception 'match_scholarships requires an authenticated user';
    end if;

    select * into v_profile from public.profiles where profiles.id = p_user_id;
    if not found then
        raise exception 'No profile row for user %', p_user_id;
    end if;

    return query
    with candidate as (
        select
            s.*,
            -- match_score: 100 base, minus penalties, plus deadline/award boosts
            (
                100
                + case when s.deadline is not null
                        and s.deadline >= current_date
                        and s.deadline <= current_date + interval '30 days'
                    then 20 else 0 end
                + case when s.amount_max is not null and s.amount_max >= 5000 then 10 else 0 end
                + case when s.amount_max is not null and s.amount_max >= 10000 then 10 else 0 end
            )::integer as score
        from public.scholarships s
        where s.active = true
          and (s.deadline is null or s.deadline >= current_date)
          and not exists (
              -- min_gpa: user gpa must meet or beat the criterion
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'min_gpa'
                and (v_profile.gpa is null
                     or v_profile.gpa < (c.criterion_value ->> 'value')::numeric)
          )
          and not exists (
              -- max_household_income
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'max_household_income'
                and (v_profile.household_income_bracket is null
                     or public.income_bracket_rank(v_profile.household_income_bracket)
                          > (c.criterion_value ->> 'rank')::integer)
          )
          and not exists (
              -- allowed_states: user state must be in the list
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'allowed_states'
                and (v_profile.state is null
                     or not (c.criterion_value ? v_profile.state))
          )
          and not exists (
              -- allowed_degree_levels
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'allowed_degree_levels'
                and (v_profile.degree_level is null
                     or not (c.criterion_value ? v_profile.degree_level::text))
          )
          and not exists (
              -- allowed_degree_fields (case-insensitive contains)
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'allowed_degree_fields'
                and (v_profile.degree_field is null
                     or not exists (
                         select 1
                         from jsonb_array_elements_text(c.criterion_value) f(field)
                         where lower(v_profile.degree_field) like '%' || lower(f.field) || '%'
                     ))
          )
          and not exists (
              -- allowed_genders
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'allowed_genders'
                and (v_profile.gender is null
                     or not (c.criterion_value ? v_profile.gender::text))
          )
          and not exists (
              -- allowed_ethnicities: user must have at least one matching ethnicity
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'allowed_ethnicities'
                and not exists (
                    select 1
                    from jsonb_array_elements_text(v_profile.ethnicities) ue(eth)
                    where c.criterion_value ? ue.eth
                )
          )
          and not exists (
              -- required_sports: user must have at least one matching sport
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'required_sports'
                and not exists (
                    select 1
                    from jsonb_array_elements_text(v_profile.sports) us(sport)
                    where c.criterion_value ? us.sport
                )
          )
          and not exists (
              -- required_extracurriculars
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'required_extracurriculars'
                and not exists (
                    select 1
                    from jsonb_array_elements_text(v_profile.extracurriculars) ue(ec)
                    where c.criterion_value ? ue.ec
                )
          )
          and not exists (
              -- first_gen_only
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'first_gen_only'
                and v_profile.first_gen_college = false
          )
          and not exists (
              -- veteran_only
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'veteran_only'
                and v_profile.veteran_status = false
          )
          and not exists (
              -- disability_only
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'disability_only'
                and v_profile.disability_status = false
          )
          and not exists (
              -- min_age
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'min_age'
                and (v_profile.birth_date is null
                     or extract(year from age(v_profile.birth_date))
                        < (c.criterion_value ->> 'value')::integer)
          )
          and not exists (
              -- max_age
              select 1 from public.scholarship_criteria c
              where c.scholarship_id = s.id
                and c.criterion_type = 'max_age'
                and (v_profile.birth_date is null
                     or extract(year from age(v_profile.birth_date))
                        > (c.criterion_value ->> 'value')::integer)
          )
    )
    select
        c.id,
        c.name,
        c.provider,
        c.description,
        c.amount_min,
        c.amount_max,
        c.deadline,
        c.application_url,
        c.score as match_score,
        uss.viewed_at,
        uss.submitted_at,
        uss.favorited_at
    from candidate c
    left join public.user_scholarship_state uss
        on uss.user_id = p_user_id and uss.scholarship_id = c.id
    order by
        c.score desc,
        c.deadline asc nulls last,
        c.amount_max desc nulls last
    limit greatest(p_limit, 1);
end;
$$;

-- Ranking helper: converts an income_bracket enum to a numeric rank so
-- criteria can compare "user's bracket <= scholarship's max" cleanly.
create or replace function public.income_bracket_rank(b public.income_bracket)
returns integer
language sql
immutable
as $$
    select case b
        when 'under_25k'          then 1
        when '25k_50k'            then 2
        when '50k_75k'            then 3
        when '75k_100k'           then 4
        when '100k_150k'          then 5
        when '150k_plus'          then 6
        when 'prefer_not_to_say'  then 99
    end
$$;

grant execute on function public.match_scholarships(uuid, integer) to authenticated;
grant execute on function public.income_bracket_rank(public.income_bracket) to authenticated;
