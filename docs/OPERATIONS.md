# Operations runbook

Reference for day-to-day operation once the app is live.

## Monitoring

- **Supabase dashboard** – Postgres CPU, slow queries, storage size, auth
  event log. Bookmark the "Query performance" tab.
- **Fly.io dashboard** – scraper machine logs (`fly logs -a velociraptor-scraper`).
- **Sentry (once wired)** – iOS crash reports and unhandled Edge Function errors.
- **PostHog / Amplitude (once wired)** – funnel: sign-up -> onboarding
  completed -> first scholarship viewed -> first favorite.

## Rate limits & abuse controls

- Postgres: 30 essays created per user per 5 minutes (enforced by RLS policy
  `essays self insert rate limit`).
- Supabase Auth: 30 sign-ups per hour per IP (default). Confirmed in
  `supabase/config.toml`.
- Scraper: Fly.io scheduled machine only, so it can't be triggered by users.
- Storage: 10 MB per file, allowlist of mime types (see `supabase/config.toml`).

## Rotating secrets

- **Supabase service role key.** Regenerate in Supabase > Settings > API,
  then `fly secrets set SUPABASE_SERVICE_ROLE_KEY=...` and redeploy the
  scraper. Also update any local `.env`.
- **APNs auth key.** Rotate in Apple Developer portal; push new PEM to
  Supabase Edge Function secrets (`supabase secrets set APNS_PRIVATE_KEY_PEM=...`).
- **Sentry DSN.** Rotate in Sentry dashboard; update the SentrySDK.start call
  in `CrashReporting.configure()`.

## Handling incidents

1. Capture a runbook entry in `docs/incidents/YYYY-MM-DD-slug.md`.
2. If it's a data breach, follow the Privacy Policy notification
   requirements and email affected users within 72 hours.
3. If the outage is Supabase-side, check https://status.supabase.com and
   post an in-app banner (feature not built yet — future work).

## Restoring from backup

Supabase Free tier keeps daily backups for 7 days; Pro tier keeps 14 days.
Recovery is manual through the Supabase dashboard. Practice this at least
once before public launch.

## Account deletion request handling

Users request deletion via the app (Profile tab > Delete account). This calls
`request_account_deletion` which inserts into `account_deletion_requests`. A
weekly manual step (or a future automated job) should:

1. Select users where `requested_at < now() - interval '7 days'`.
2. Call `supabase.auth.admin.deleteUser(userId)` for each.
3. Update `account_deletion_requests.completed_at`.

The `on delete cascade` FKs remove all their data automatically.

## Cost cheatsheet (as of 2026)

- Supabase Free: 500 MB DB, 1 GB storage, 50k MAU. Enough for early beta.
- Supabase Pro ($25/mo): 8 GB DB, 100 GB storage, daily backups, no auto-pause.
- Fly.io scraper: <$5/mo for a scheduled machine that runs a few minutes/day.
- APNs: free.
