# Velociraptor scraper

Python worker that ingests scholarships into Supabase. Replaces the legacy `webscraper/` Flask stub.

## Layout

- `scraper/pipeline.py` — Typer CLI orchestrator. Runs one or more sources and upserts results.
- `scraper/sources/` — one module per source; each declares its slug, whether its ToS/robots allows crawling, and yields normalized `NormalizedScholarship` records.
- `scraper/normalize.py` — dataclass + normalization helpers used by every source.
- `scraper/dedupe.py` — key generation, so re-runs don't create duplicate rows.
- `scraper/supabase_client.py` — thin wrapper around the service-role client.
- `data/manual_seed.yaml` — curated seed data used to bootstrap dev environments.
- `admin/cli.py` — CLI for hand-adding, editing, or deactivating scholarships.

## Install locally

```bash
uv venv
source .venv/bin/activate
uv pip install -e .
```

Make sure the repo root `.env` contains `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY`.

## Run a source

```bash
python -m scraper.pipeline run --sources manual_seed
python -m scraper.pipeline run --sources federal_grants
python -m scraper.pipeline run --sources manual_seed,state_california
```

## Add a scholarship by hand

```bash
python -m admin.cli add --name "Foo Scholarship" --amount-max 5000 --url https://example.org
python -m admin.cli deactivate --id <uuid>
```

## Deploy to Fly.io

```bash
fly launch --no-deploy   # first time only, accept defaults for the app name
fly secrets set \
    SUPABASE_URL=... \
    SUPABASE_SERVICE_ROLE_KEY=...
fly deploy
```

The Fly `[[services]]` block is intentionally empty; this is a worker that runs on a
schedule via `[processes] cron` in `fly.toml`.
