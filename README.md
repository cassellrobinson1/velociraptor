# Velociraptor

Scholarship app monorepo containing the iOS UI and Flask web scraper/API backend.

## Projects

- **scholarship_app_ui** — SwiftUI iOS front end for browsing scholarships
- **webscraper** — Flask REST API and scholarship data loader
- **docker-compose.yml** — Local development stack (Postgres + Flask API)

## Local development

```bash
docker compose up --build
```

The API runs on port 6000 and Postgres on port 5432. Database credentials in `docker-compose.yml` are for local development only.
