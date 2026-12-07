"""Muscle volume & fatigue engine (محرك التحليل العضلي).

Primary muscle  -> sets * 1.0   (مباشر)
Secondary muscle -> sets * 0.5  (غير مباشر)
"""
from __future__ import annotations

from dataclasses import dataclass, field
from enum import Enum
from typing import Iterable

PRIMARY_FACTOR = 1.0
SECONDARY_FACTOR = 0.5

OVERLOAD_ABOVE = 18.0        # > 18 effective sets  -> حمل زائد
LOW_BELOW = 8.0              # < 8                  -> نقص حجم
OPTIMAL_MIN, OPTIMAL_MAX = 10.0, 16.0
INDIRECT_RATIO_LIMIT = 0.55  # indirect / effective > 0.55 -> تشتت تحفيز

MUSCLES: tuple[str, ...] = (
    "chest", "upper_back_lats", "front_delts", "rear_delts",
    "triceps", "biceps", "quads", "hamstrings_glutes",
)


class Status(str, Enum):
    OVERLOAD = "overload"          # تنبيه إجهاد مفصلي / حمل زائد
    LOW = "low"                    # نقص حجم أسبوعي
    BELOW_OPTIMAL = "below_optimal"  # 8 – <10
    OPTIMAL = "optimal"            # 10 – 16
    ABOVE_OPTIMAL = "above_optimal"  # >16 – 18


@dataclass(frozen=True)
class WorkItem:
    sets: int
    primary: tuple[str, ...]
    secondary: tuple[str, ...] = ()


@dataclass
class MuscleVolume:
    muscle: str
    direct: float = 0.0     # جولات مباشرة (1.0x)
    indirect: float = 0.0   # المساهمة غير المباشرة بعد الضرب في 0.5
    status: Status = Status.LOW
    overlap_warning: bool = False
    messages_ar: list[str] = field(default_factory=list)

    @property
    def effective(self) -> float:
        return self.direct + self.indirect

    @property
    def indirect_ratio(self) -> float:
        return self.indirect / self.effective if self.effective else 0.0


def _classify(eff: float) -> Status:
    if eff > OVERLOAD_ABOVE:
        return Status.OVERLOAD
    if eff < LOW_BELOW:
        return Status.LOW
    if eff < OPTIMAL_MIN:
        return Status.BELOW_OPTIMAL
    if eff <= OPTIMAL_MAX:
        return Status.OPTIMAL
    return Status.ABOVE_OPTIMAL


_MSG = {
    Status.OVERLOAD: "حمل زائد: الجولات الفعّالة فوق 18 أسبوعياً، خطر إجهاد مفصلي",
    Status.LOW: "نقص حجم: أقل من 8 جولات فعّالة (المثالي 10–16)",
    Status.BELOW_OPTIMAL: "قريب من المثالي: ارفع الحجم إلى 10 جولات على الأقل",
    Status.OPTIMAL: "نطاق نمو متوازن ومثالي",
    Status.ABOVE_OPTIMAL: "أعلى من المثالي: راقب الاستشفاء",
}


def analyze(items: Iterable[WorkItem], muscles: Iterable[str] = MUSCLES) -> dict[str, MuscleVolume]:
    """Weekly volume per muscle with diagnosis."""
    out = {m: MuscleVolume(m) for m in muscles}
    for it in items:
        if it.sets <= 0:
            continue
        for m in set(it.primary):
            out.setdefault(m, MuscleVolume(m)).direct += it.sets * PRIMARY_FACTOR
        for m in set(it.secondary) - set(it.primary):  # لا نحسب العضلة مرتين في نفس التمرين
            out.setdefault(m, MuscleVolume(m)).indirect += it.sets * SECONDARY_FACTOR

    for mv in out.values():
        mv.status = _classify(mv.effective)
        mv.messages_ar = [_MSG[mv.status]]
        if mv.indirect > 0 and mv.indirect_ratio > INDIRECT_RATIO_LIMIT:
            mv.overlap_warning = True
            mv.messages_ar.append("تداخل: أغلب التحفيز غير مباشر من التمارين المركبة، أضف تمريناً مباشراً")
    return out
