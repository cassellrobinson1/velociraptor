from __future__ import annotations

from dataclasses import dataclass, field
from datetime import date
from typing import Any


VALID_CRITERION_TYPES = {
    "min_gpa",
    "max_household_income",
    "allowed_states",
    "allowed_degree_levels",
    "allowed_degree_fields",
    "allowed_genders",
    "allowed_ethnicities",
    "required_sports",
    "required_extracurriculars",
    "first_gen_only",
    "veteran_only",
    "disability_only",
    "min_age",
    "max_age",
}


@dataclass
class NormalizedCriterion:
    type: str
    value: Any

    def __post_init__(self) -> None:
        if self.type not in VALID_CRITERION_TYPES:
            raise ValueError(f"Unknown criterion type: {self.type}")


@dataclass
class NormalizedScholarship:
    name: str
    application_url: str
    provider: str | None = None
    description: str | None = None
    amount_min: float | None = None
    amount_max: float | None = None
    deadline: date | None = None
    source: str = "scraped"
    source_ref: str | None = None
    criteria: list[NormalizedCriterion] = field(default_factory=list)

    def to_row(self) -> dict[str, Any]:
        return {
            "name": self.name.strip(),
            "provider": (self.provider or "").strip() or None,
            "description": self.description,
            "amount_min": self.amount_min,
            "amount_max": self.amount_max,
            "deadline": self.deadline.isoformat() if self.deadline else None,
            "application_url": self.application_url.strip(),
            "source": self.source,
            "source_ref": self.source_ref,
            "active": True,
        }

    def criterion_rows(self, scholarship_id: str) -> list[dict[str, Any]]:
        return [
            {
                "scholarship_id": scholarship_id,
                "criterion_type": c.type,
                "criterion_value": _wrap_criterion_value(c),
            }
            for c in self.criteria
        ]


def _wrap_criterion_value(c: NormalizedCriterion) -> Any:
    """Ensures every criterion.value is a JSON-native structure the app expects.

    Numeric singletons get wrapped as `{"value": n}` so the SQL matcher can pull
    `criterion_value ->> 'value'` uniformly.
    """
    if c.type in {"min_gpa", "min_age", "max_age"}:
        if isinstance(c.value, dict):
            return c.value
        return {"value": float(c.value) if c.type == "min_gpa" else int(c.value)}
    if c.type == "max_household_income":
        if isinstance(c.value, dict):
            return c.value
        return {"rank": int(c.value)}
    if c.type in {"first_gen_only", "veteran_only", "disability_only"}:
        return bool(c.value)
    if isinstance(c.value, (list, tuple, set)):
        return list(c.value)
    if isinstance(c.value, (str, int, float, bool)):
        return [c.value]
    return c.value
