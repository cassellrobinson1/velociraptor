"""Loads scholarships from the hand-curated YAML seed file.

Used to bootstrap dev / staging environments with a coherent set of real
scholarships without waiting on scraper adapters.
"""
from __future__ import annotations

from datetime import date
from pathlib import Path
from typing import Any, Iterable

import yaml

from ..normalize import NormalizedCriterion, NormalizedScholarship
from ..settings import DATA_DIR
from . import Source


SEED_PATH = DATA_DIR / "manual_seed.yaml"


def _parse_deadline(raw: Any) -> date | None:
    if raw is None:
        return None
    if isinstance(raw, date):
        return raw
    return date.fromisoformat(str(raw))


def _parse_criteria(raw_list: list[dict[str, Any]] | None) -> list[NormalizedCriterion]:
    if not raw_list:
        return []
    return [NormalizedCriterion(type=c["type"], value=c["value"]) for c in raw_list]


def fetch() -> Iterable[NormalizedScholarship]:
    with SEED_PATH.open("r", encoding="utf-8") as fh:
        payload = yaml.safe_load(fh) or {}
    for raw in payload.get("scholarships", []):
        yield NormalizedScholarship(
            name=raw["name"],
            provider=raw.get("provider"),
            description=raw.get("description"),
            amount_min=raw.get("amount_min"),
            amount_max=raw.get("amount_max"),
            deadline=_parse_deadline(raw.get("deadline")),
            application_url=raw["application_url"],
            source="manual",
            source_ref="manual_seed.yaml",
            criteria=_parse_criteria(raw.get("criteria")),
        )


SOURCE = Source(
    slug="manual_seed",
    description=f"Curated YAML seed at {SEED_PATH.name} (~50 real scholarships).",
    robots_allowed=True,
    fetch=fetch,
)
