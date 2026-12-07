"""Auto-deload (التخفيف التلقائي للأحمال).

Rules (قابلة للتعديل من هنا):
- Red readiness (< 50%): every item -> sets * 0.6, weight * 0.9
- Active injury on a muscle: items whose PRIMARY muscle is injured -> sets * 0.5, weight * 0.8
  (the stronger reduction wins; sets never go below 1)
"""
from __future__ import annotations

import math
from dataclasses import dataclass, replace

READINESS_RED = 50
READINESS_SETS, READINESS_WEIGHT = 0.6, 0.9
INJURY_SETS, INJURY_WEIGHT = 0.5, 0.8


def readiness_band(score: int) -> str:
    if score >= 75:
        return "green"
    if score >= 50:
        return "amber"
    return "red"


@dataclass(frozen=True)
class PlanItem:
    item_id: str
    sets: int
    weight_kg: float | None
    primary: tuple[str, ...]


@dataclass(frozen=True)
class DeloadChange:
    item_id: str
    before: PlanItem
    after: PlanItem
    reason: str


def _round_weight(w: float) -> float:
    return round(w * 2) / 2  # أقرب 0.5 كغ


def auto_deload(items: list[PlanItem], readiness_score: int | None,
                injured_muscles: set[str]) -> list[DeloadChange]:
    changes: list[DeloadChange] = []
    red = readiness_score is not None and readiness_score < READINESS_RED
    for it in items:
        sf, wf, reasons = 1.0, 1.0, []
        if red:
            sf, wf = min(sf, READINESS_SETS), min(wf, READINESS_WEIGHT)
            reasons.append(f"readiness<{READINESS_RED}")
        hit = injured_muscles.intersection(it.primary)
        if hit:
            sf, wf = min(sf, INJURY_SETS), min(wf, INJURY_WEIGHT)
            reasons.append("injury:" + ",".join(sorted(hit)))
        if not reasons:
            continue
        new_sets = max(1, math.floor(it.sets * sf))
        new_w = _round_weight(it.weight_kg * wf) if it.weight_kg else it.weight_kg
        after = replace(it, sets=new_sets, weight_kg=new_w)
        if after != it:
            changes.append(DeloadChange(it.item_id, it, after, "; ".join(reasons)))
    return changes
