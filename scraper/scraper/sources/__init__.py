"""Scraper source registry.

Sources are self-declaring: each module exports a `SOURCE` constant of type
`Source`. Registering a source here is enough to make it appear in the
`scraper-cli list-sources` output and be runnable from the pipeline.
"""
from __future__ import annotations

from dataclasses import dataclass
from importlib import import_module
from typing import Callable, Iterable

from ..normalize import NormalizedScholarship


@dataclass
class Source:
    slug: str
    description: str
    robots_allowed: bool
    fetch: Callable[[], Iterable[NormalizedScholarship]]


SOURCES: dict[str, str] = {
    "manual_seed": "scraper.sources.manual_seed",
    "federal_grants": "scraper.sources.federal_grants",
    "state_california": "scraper.sources.state_california",
}


def load(slug: str) -> Source:
    module_path = SOURCES[slug]
    module = import_module(module_path)
    src = getattr(module, "SOURCE")
    if not isinstance(src, Source):
        raise TypeError(f"{module_path}.SOURCE must be a Source instance")
    return src
