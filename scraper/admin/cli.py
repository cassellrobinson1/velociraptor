from __future__ import annotations

from datetime import date
from typing import Optional

import typer
from rich.console import Console
from rich.table import Table

from scraper.normalize import NormalizedCriterion, NormalizedScholarship
from scraper.supabase_client import service_client
from scraper.upsert import upsert_scholarships


app = typer.Typer(add_completion=False, help="Hand-curation CLI for scholarships.")
console = Console()


@app.command()
def add(
    name: str = typer.Option(..., prompt=True),
    url: str = typer.Option(..., "--url", prompt="Application URL"),
    provider: Optional[str] = typer.Option(None),
    description: Optional[str] = typer.Option(None),
    amount_min: Optional[float] = typer.Option(None),
    amount_max: Optional[float] = typer.Option(None),
    deadline: Optional[str] = typer.Option(
        None, help="ISO date, e.g., 2027-03-01."
    ),
) -> None:
    """Add or replace a single scholarship by application URL."""
    parsed_deadline = date.fromisoformat(deadline) if deadline else None
    item = NormalizedScholarship(
        name=name,
        provider=provider,
        description=description,
        amount_min=amount_min,
        amount_max=amount_max,
        deadline=parsed_deadline,
        application_url=url,
        source="manual",
        source_ref="admin.cli",
    )
    result = upsert_scholarships([item])
    console.print(
        f"Inserted={result.inserted} Updated={result.updated} "
        f"Skipped={result.skipped} Errors={result.errors}"
    )


@app.command()
def deactivate(id: str = typer.Argument(..., help="Scholarship UUID")) -> None:
    """Soft-deactivate a scholarship so it stops appearing in matches."""
    client = service_client()
    response = (
        client.table("scholarships")
        .update({"active": False})
        .eq("id", id)
        .execute()
    )
    if not response.data:
        console.print(f"[yellow]No scholarship with id {id}[/yellow]")
        raise typer.Exit(code=1)
    console.print(f"[green]Deactivated[/green] {response.data[0]['name']}")


@app.command()
def reactivate(id: str = typer.Argument(...)) -> None:
    """Reactivate a previously deactivated scholarship."""
    client = service_client()
    response = (
        client.table("scholarships")
        .update({"active": True})
        .eq("id", id)
        .execute()
    )
    if not response.data:
        console.print(f"[yellow]No scholarship with id {id}[/yellow]")
        raise typer.Exit(code=1)
    console.print(f"[green]Reactivated[/green] {response.data[0]['name']}")


@app.command("list")
def list_all(
    active: bool = typer.Option(True, "--active/--inactive"),
    limit: int = typer.Option(20, "--limit", "-n"),
) -> None:
    """List scholarships (active by default)."""
    client = service_client()
    response = (
        client.table("scholarships")
        .select("id, name, provider, amount_max, deadline, active")
        .eq("active", active)
        .order("updated_at", desc=True)
        .limit(limit)
        .execute()
    )
    table = Table(title="Scholarships")
    table.add_column("id"); table.add_column("name"); table.add_column("provider")
    table.add_column("max"); table.add_column("deadline")
    for row in response.data or []:
        table.add_row(
            str(row["id"])[:8],
            row.get("name") or "",
            row.get("provider") or "",
            str(row.get("amount_max") or ""),
            str(row.get("deadline") or ""),
        )
    console.print(table)


@app.command("add-criterion")
def add_criterion(
    scholarship_id: str = typer.Argument(...),
    type: str = typer.Option(..., "--type"),
    value: str = typer.Option(..., help="JSON value; e.g., '[\"CA\"]' or '{\"value\":3.5}'"),
) -> None:
    """Attach a criterion to an existing scholarship."""
    import json
    parsed_value = json.loads(value)
    crit = NormalizedCriterion(type=type, value=parsed_value)
    client = service_client()
    client.table("scholarship_criteria").insert(
        [{
            "scholarship_id": scholarship_id,
            "criterion_type": crit.type,
            "criterion_value": crit.value,
        }]
    ).execute()
    console.print(f"[green]Added criterion[/green] {type} to {scholarship_id}")


if __name__ == "__main__":
    app()
