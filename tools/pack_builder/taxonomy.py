"""The twelve launch niches, their stable ids and their Overture predicates.

Ids are frozen for pack format v1 (PACK_FORMAT.md §3): the pack stores
``niche_id``, and the reader resolves it through the pack's own ``niches`` table,
so renumbering here would break every existing pack rather than silently
relabelling rows. Add new niches at the end.

The predicates are the measured ones from
`docs/engine/D1_MEASUREMENT_PLAN.md`; changing one changes what a niche means and
needs a fresh measurement, not just an edit.
"""

from __future__ import annotations

from dataclasses import dataclass


@dataclass(frozen=True)
class Niche:
    """One launch niche."""

    id: int
    name: str
    predicate: str


NICHES: tuple[Niche, ...] = (
    Niche(1, "Dentists", "basic_category = 'dental_clinic'"),
    Niche(2, "Cafes", "basic_category = 'cafe'"),
    Niche(3, "Gyms", "basic_category IN ('gym','fitness_studio')"),
    Niche(4, "Salons", "basic_category = 'personal_or_beauty_service'"),
    Niche(5, "Restaurants", "basic_category = 'restaurant'"),
    Niche(6, "Real Estate Agents", "basic_category = 'real_estate_service'"),
    Niche(7, "Lawyers", "basic_category = 'attorney_or_law_firm'"),
    Niche(
        8,
        "Clinics",
        "basic_category IN ('primary_care_or_general_clinic','pediatric_clinic',"
        "'vision_or_eye_care_clinic','urgent_care_clinic','walk_in_clinic',"
        "'behavioral_or_mental_health_clinic')",
    ),
    Niche(9, "Hotels", "basic_category = 'hotel'"),
    Niche(10, "Schools", "list_contains(taxonomy.hierarchy, 'school')"),
    Niche(
        11,
        "Coaching Centers",
        "basic_category IN ('tutoring_service','specialty_school')",
    ),
    Niche(12, "Interior Designers", "list_contains(taxonomy.hierarchy, 'interior_design')"),
)

BY_ID = {niche.id: niche for niche in NICHES}
BY_NAME = {niche.name: niche for niche in NICHES}


def niche_sql() -> str:
    """One predicate matching any launch niche."""
    return " OR ".join(f"({niche.predicate})" for niche in NICHES)


def niche_case() -> str:
    """A CASE expression mapping a row to its ``niche_id``.

    Ordered so a broad predicate (Restaurants, Schools) never claims a row that a
    narrower one already matched: the first ``WHEN`` wins, and the tuple order is
    the priority order.
    """
    whens = " ".join(
        f"WHEN {niche.predicate} THEN {niche.id}" for niche in NICHES
    )
    return f"CASE {whens} ELSE NULL END"
