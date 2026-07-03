"""California Student Aid Commission (CSAC) state-level programs.

CSAC publications are considered state government works. csac.ca.gov robots.txt
allows the pages we reference. Static list for now; upgrade to HTML parsing
when we're ready.
"""
from __future__ import annotations

from typing import Iterable

from ..normalize import NormalizedCriterion, NormalizedScholarship
from . import Source


def fetch() -> Iterable[NormalizedScholarship]:
    yield NormalizedScholarship(
        name="California Middle Class Scholarship",
        provider="California Student Aid Commission",
        description=(
            "For California undergrads at UC and CSU campuses with family income and "
            "assets below the annual cap."
        ),
        amount_max=8000,
        application_url="https://www.csac.ca.gov/middle-class-scholarship",
        source="scraped",
        source_ref="csac.ca.gov:mcs",
        criteria=[
            NormalizedCriterion("allowed_states", ["CA"]),
            NormalizedCriterion("max_household_income", {"rank": 5}),
        ],
    )
    yield NormalizedScholarship(
        name="Cal Grant (California)",
        provider="California Student Aid Commission",
        description=(
            "Need-based grant for California residents attending qualifying California colleges."
        ),
        amount_max=14226,
        application_url="https://www.csac.ca.gov/cal-grants",
        source="scraped",
        source_ref="csac.ca.gov:cal-grant",
        criteria=[
            NormalizedCriterion("allowed_states", ["CA"]),
            NormalizedCriterion("max_household_income", {"rank": 4}),
        ],
    )
    yield NormalizedScholarship(
        name="Chafee Grant for Foster Youth",
        provider="California Student Aid Commission",
        description=(
            "For current or former foster youth (California) to help pay for college or career training."
        ),
        amount_max=5000,
        application_url="https://www.csac.ca.gov/chafee-grant",
        source="scraped",
        source_ref="csac.ca.gov:chafee",
        criteria=[NormalizedCriterion("allowed_states", ["CA"])],
    )


SOURCE = Source(
    slug="state_california",
    description="California Student Aid Commission state programs.",
    robots_allowed=True,
    fetch=fetch,
)
