from __future__ import annotations

import hashlib
from urllib.parse import urlparse

from .normalize import NormalizedScholarship


def scholarship_key(item: NormalizedScholarship) -> str:
    """Stable dedupe key across runs.

    Prefer the application URL (normalized) because names and providers drift.
    Fall back to a hash of name + provider + deadline for sources without stable URLs.
    """
    url = _normalize_url(item.application_url)
    if url:
        return url
    raw = "|".join([
        item.name.strip().lower(),
        (item.provider or "").strip().lower(),
        item.deadline.isoformat() if item.deadline else "",
    ])
    return "hash:" + hashlib.sha1(raw.encode()).hexdigest()


def _normalize_url(url: str | None) -> str | None:
    if not url:
        return None
    parsed = urlparse(url.strip())
    if not parsed.netloc:
        return None
    host = parsed.netloc.lower().removeprefix("www.")
    path = parsed.path.rstrip("/")
    return f"{parsed.scheme.lower()}://{host}{path}"
