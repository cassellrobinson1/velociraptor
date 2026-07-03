from __future__ import annotations

from dataclasses import dataclass
from typing import Iterable

from rich.console import Console

from .dedupe import scholarship_key
from .normalize import NormalizedScholarship
from .supabase_client import service_client


console = Console()


@dataclass
class UpsertResult:
    inserted: int = 0
    updated: int = 0
    skipped: int = 0
    errors: int = 0


def upsert_scholarships(items: Iterable[NormalizedScholarship]) -> UpsertResult:
    """Upserts each scholarship (and its criteria) into Supabase.

    Uses `application_url` as the conflict target because the DB has a unique
    constraint on it. Criteria for a scholarship are replaced on every run so
    the source is the authoritative representation.
    """
    client = service_client()
    result = UpsertResult()

    seen: dict[str, NormalizedScholarship] = {}
    for item in items:
        key = scholarship_key(item)
        if key in seen:
            result.skipped += 1
            continue
        seen[key] = item

    for item in seen.values():
        row = item.to_row()
        try:
            response = (
                client.table("scholarships")
                .upsert(row, on_conflict="application_url")
                .execute()
            )
        except Exception as exc:
            result.errors += 1
            console.print(f"[red]Failed to upsert[/red] {item.name}: {exc}")
            continue

        data = response.data or []
        if not data:
            result.errors += 1
            console.print(f"[yellow]No row returned for[/yellow] {item.name}")
            continue

        scholarship_id = data[0]["id"]
        was_updated = data[0].get("created_at") != data[0].get("updated_at")
        if was_updated:
            result.updated += 1
        else:
            result.inserted += 1

        # Replace criteria in one round trip.
        client.table("scholarship_criteria").delete().eq(
            "scholarship_id", scholarship_id
        ).execute()
        criterion_rows = item.criterion_rows(scholarship_id)
        if criterion_rows:
            client.table("scholarship_criteria").insert(criterion_rows).execute()

    return result
