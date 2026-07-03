"""Federal student-aid grants sourced from the U.S. Department of Education
studentaid.gov public pages.

Federal government publications are typically in the public domain, and
studentaid.gov robots.txt permits crawling of `/understand-aid/*`.

For MVP the fetcher returns a small hand-verified static list rather than
parsing HTML. Swap `fetch()` for a real HTML/JSON scraper when we're ready to
handle deadline/amount drift automatically.
"""
from __future__ import annotations

from typing import Iterable

from ..normalize import NormalizedCriterion, NormalizedScholarship
from . import Source


def fetch() -> Iterable[NormalizedScholarship]:
    yield NormalizedScholarship(
        name="Federal Pell Grant",
        provider="U.S. Department of Education",
        description=(
            "Need-based federal grant for undergraduate students. Award varies annually "
            "based on FAFSA data."
        ),
        amount_min=750,
        amount_max=7395,
        application_url="https://studentaid.gov/understand-aid/types/grants/pell",
        source="scraped",
        source_ref="studentaid.gov:pell",
        criteria=[
            NormalizedCriterion(
                "allowed_degree_levels", ["associate", "bachelor", "certificate"]
            ),
            NormalizedCriterion("max_household_income", {"rank": 3}),
        ],
    )
    yield NormalizedScholarship(
        name="Federal Supplemental Educational Opportunity Grant (FSEOG)",
        provider="U.S. Department of Education",
        description="Campus-based need grant for undergraduates with exceptional financial need.",
        amount_min=100,
        amount_max=4000,
        application_url="https://studentaid.gov/understand-aid/types/grants/fseog",
        source="scraped",
        source_ref="studentaid.gov:fseog",
        criteria=[
            NormalizedCriterion(
                "allowed_degree_levels", ["associate", "bachelor", "certificate"]
            ),
            NormalizedCriterion("max_household_income", {"rank": 2}),
        ],
    )
    yield NormalizedScholarship(
        name="TEACH Grant",
        provider="U.S. Department of Education",
        description=(
            "Up to $4,000 per year for students planning to teach in a high-need field "
            "at a low-income school."
        ),
        amount_max=4000,
        application_url="https://studentaid.gov/understand-aid/types/grants/teach",
        source="scraped",
        source_ref="studentaid.gov:teach",
        criteria=[NormalizedCriterion("allowed_degree_fields", ["education", "teaching"])],
    )
    yield NormalizedScholarship(
        name="Iraq and Afghanistan Service Grant",
        provider="U.S. Department of Education",
        description=(
            "For students whose parent or guardian died as a result of military service "
            "in Iraq or Afghanistan after 9/11."
        ),
        amount_max=7395,
        application_url="https://studentaid.gov/understand-aid/types/grants/iraq-afghanistan-service",
        source="scraped",
        source_ref="studentaid.gov:iraq-afghanistan",
    )


SOURCE = Source(
    slug="federal_grants",
    description="U.S. Department of Education studentaid.gov federal grants.",
    robots_allowed=True,
    fetch=fetch,
)
