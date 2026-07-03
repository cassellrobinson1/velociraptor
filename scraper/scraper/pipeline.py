from __future__ import annotations

from importlib import import_module
from typing import Optional

import typer
from rich.console import Console
from rich.table import Table

from .sources import registry
from .upsert import UpsertResult, upsert_scholarships


app = typer.Typer(add_completion=False, help="Velociraptor scholarship ingestion pipeline.")
console = Console()


def _resolve_sources(names: list[str]) -> list[str]:
    if not names:
        return list(registry.SOURCES)
    unknown = [n for n in names if n not in registry.SOURCES]
    if unknown:
        raise typer.BadParameter(
            f"Unknown source(s): {', '.join(unknown)}. Available: {', '.join(registry.SOURCES)}"
        )
    return names


@app.command()
def run(
    sources: Optional[str] = typer.Option(
        None, "--sources", "-s",
        help="Comma-separated source slugs to run. Defaults to every registered source.",
    ),
    dry_run: bool = typer.Option(False, "--dry-run", help="Show what would be upserted."),
) -> None:
    """Fetch, normalize, dedupe, and upsert scholarships from the given sources."""
    source_names = _resolve_sources(
        [s.strip() for s in (sources or "").split(",") if s.strip()]
    )

    grand_total = UpsertResult()
    per_source: dict[str, UpsertResult] = {}

    for name in source_names:
        console.rule(f"[bold]{name}")
        source = registry.load(name)
        if not source.robots_allowed:
            console.print(
                f"[yellow]Skipping[/yellow] {name}: robots/ToS not verified. "
                "Set robots_allowed = True in the module to enable."
            )
            continue

        items = list(source.fetch())
        console.print(f"Fetched {len(items)} candidate scholarship(s)")

        if dry_run:
            for item in items[:5]:
                console.print(f"  - {item.name} ({item.application_url})")
            per_source[name] = UpsertResult(skipped=len(items))
            continue

        result = upsert_scholarships(items)
        per_source[name] = result
        grand_total.inserted += result.inserted
        grand_total.updated  += result.updated
        grand_total.skipped  += result.skipped
        grand_total.errors   += result.errors

    _print_summary(per_source, grand_total)


@app.command("list-sources")
def list_sources() -> None:
    """Print every registered source and whether it is safe to run."""
    table = Table(title="Registered sources")
    table.add_column("Slug")
    table.add_column("Robots OK")
    table.add_column("Description")
    for slug in registry.SOURCES:
        src = registry.load(slug)
        table.add_row(slug, "yes" if src.robots_allowed else "no", src.description)
    console.print(table)


def _print_summary(per_source: dict[str, UpsertResult], grand: UpsertResult) -> None:
    table = Table(title="Ingestion summary")
    table.add_column("Source")
    table.add_column("Inserted", justify="right")
    table.add_column("Updated", justify="right")
    table.add_column("Skipped", justify="right")
    table.add_column("Errors", justify="right")
    for name, r in per_source.items():
        table.add_row(name, str(r.inserted), str(r.updated), str(r.skipped), str(r.errors))
    table.add_row(
        "TOTAL",
        str(grand.inserted), str(grand.updated),
        str(grand.skipped), str(grand.errors),
        style="bold",
    )
    console.print(table)


if __name__ == "__main__":
    app()
