FROM python:3.12-slim-bookworm AS base

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates \
 && rm -rf /var/lib/apt/lists/*

COPY pyproject.toml README.md ./
COPY scraper ./scraper
COPY admin ./admin
COPY data ./data

RUN pip install --upgrade pip \
 && pip install .

# Default command runs every enabled source once.
# Fly.io machines will invoke this on the cron schedule declared in fly.toml.
CMD ["python", "-m", "scraper.pipeline", "run"]
