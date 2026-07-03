# Velociraptor

Scholarship discovery app for US students. Personalized matches, essay/answer library, favorites, and view/submit tracking.

## Layout

- `scholarship_app_ui/` — SwiftUI iOS app (the client)
- `scraper/` — Python worker that ingests scholarships from public sources into Supabase (Phase 2 onward)
- `supabase/` — Postgres schema, RLS policies, and the `match_scholarships` RPC as migrations
- `admin/` — Curation CLI for hand-adding or editing scholarships
- `webscraper/` — Legacy Flask stub, retained temporarily; replaced by `scraper/`
- `docker-compose.yml` — Legacy local Postgres, retained temporarily; replaced by Supabase

## Architecture

```
iOS App (SwiftUI)
    |
    | supabase-swift SDK
    v
Supabase (Auth + Postgres + Storage)
    ^
    | service_role
    |
Python Scraper (Fly.io)  --->  data.gov / grants.gov / allowed state and university pages
Admin CLI (local)        --->
```

- iOS never talks to the scraper directly; both write into the same Supabase Postgres.
- Row Level Security keeps each user's profile, essays, and interaction state private.
- The scholarships table is world-readable to authenticated users; only `service_role` (scraper + admin CLI) can write.

## Getting started

See [docs/SETUP.md](docs/SETUP.md) for the full walkthrough. The short version:

1. Create a Supabase project, copy keys into `.env` (see `.env.example`)
2. `supabase link --project-ref ...` then `supabase db push` to apply the schema
3. `python -m scraper.pipeline --sources manual_seed` to load hand-curated scholarships
4. Open the Xcode project in `scholarship_app_ui/` and run

## Roadmap

Phased delivery is tracked in the plan file at `.cursor/plans/scholarship_app_rebuild_*.plan.md`.

- **Phase 0** — Supabase project + schema + iOS restructure (done as scaffolding lands)
- **Phase 1** — MVP: auth, onboarding, Discover, Favorites, Essays, Profile
- **Phase 2** — Scraper worker on Fly.io + admin CLI
- **Phase 3** — Push notifications, analytics, TestFlight beta
- **Phase 4** — App Store readiness (privacy, moderation, account deletion, submission)
