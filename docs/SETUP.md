# Setup guide

This walks through everything needed to run the scholarship app end to end. Follow the phases in order.

## Prerequisites

- macOS with Xcode 15+ (for the iOS app)
- Python 3.12+ (for the scraper)
- Node 20+ (only needed if you author Supabase Edge Functions in Phase 3)
- Homebrew

## 1. Install tooling

```bash
brew install supabase/tap/supabase   # Supabase CLI
brew install flyctl                   # Fly.io CLI (for Phase 2 deploy)
brew install uv                       # Fast Python package manager
```

## 2. Create the Supabase project (Phase 0)

1. Go to https://supabase.com and sign up (GitHub sign in is easiest).
2. Click **New project**:
   - Name: `velociraptor`
   - Database password: generate one and save it in your password manager
   - Region: pick the one closest to you
   - Pricing: **Free**
3. Once the project is provisioned, go to **Settings > API** and copy:
   - Project URL
   - `anon` public key
   - `service_role` secret key
4. Copy `.env.example` to `.env` at the repo root and paste those values in. Also grab the direct connection string from **Settings > Database > Connection string > URI**.

## 3. Push the schema

From the repo root:

```bash
supabase link --project-ref YOUR-PROJECT-REF
supabase db push
```

This applies everything in `supabase/migrations/` to your remote project. It creates all tables, RLS policies, and the `match_scholarships` function.

## 4. Enable Sign in with Apple (needed for Phase 1)

You need a paid **Apple Developer account** ($99/yr).

1. In the Apple Developer portal, create a Services ID and enable **Sign in with Apple**.
2. Configure it with the Supabase callback URL shown in **Supabase > Authentication > Providers > Apple**.
3. Toggle Apple on in Supabase and paste in the Services ID + secret.
4. In Xcode, open **ScholarshipApp target > Signing & Capabilities**, click **+ Capability**, and add **Sign in with Apple**.

## 5. Seed some scholarships

```bash
uv venv
source .venv/bin/activate
uv pip install -e ./scraper
python -m scraper.pipeline --sources manual_seed
```

## 6. Run the iOS app

Open `scholarship_app_ui/ScholarshipApp/ScholarshipApp.xcodeproj` in Xcode, select the ScholarshipApp scheme + an iPhone simulator, and run.

The first launch will send you into onboarding after auth. If your seeded scholarships match the profile you enter, they'll show up in the Discover tab.

## Deploying the scraper (Phase 2)

```bash
cd scraper
fly launch --name velociraptor-scraper
fly secrets set SUPABASE_URL=... SUPABASE_SERVICE_ROLE_KEY=...
fly deploy
```

A machine will run on the cron schedule declared in `fly.toml` and upsert scholarships into Supabase.
