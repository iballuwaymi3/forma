"""Coach billing + founding-coach commission (الفوترة والعمولات)."""
from __future__ import annotations

from dataclasses import dataclass
from datetime import date, timedelta
from decimal import ROUND_HALF_UP, Decimal

BASE_PRICE = Decimal("250")      # أول 10 متدربين
BASE_SEATS = 10
EXTRA_SEAT_PRICE = Decimal("20")  # لكل متدرب إضافي
VAT_RATE = Decimal("0.15")
QUALIFY_WINDOW_DAYS = 90
PAID_CYCLES_TO_QUALIFY = 2


def _money(x: Decimal) -> Decimal:
    return x.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)


def monthly_fee(active_trainees: int) -> Decimal:
    """250 SAR up to 10 active trainees, +20 SAR for each one after."""
    if active_trainees < 0:
        raise ValueError("active_trainees must be >= 0")
    extra = max(0, active_trainees - BASE_SEATS)
    return _money(BASE_PRICE + extra * EXTRA_SEAT_PRICE)


def with_vat(amount: Decimal) -> tuple[Decimal, Decimal]:
    vat = _money(amount * VAT_RATE)
    return vat, _money(amount + vat)


def commission_rate(qualified_count: int) -> Decimal:
    """0 coaches -> 0%, 1–11 -> 15%, 12–24 -> 20%, 25+ -> 25%."""
    if qualified_count <= 0:
        return Decimal("0")
    if qualified_count <= 11:
        return Decimal("0.15")
    if qualified_count <= 24:
        return Decimal("0.20")
    return Decimal("0.25")


@dataclass(frozen=True)
class Referred:
    referred_on: date
    paid_cycles: int
    qualified_on: date | None  # date of the 2nd paid invoice
    is_active: bool


def is_qualified(r: Referred) -> bool:
    return r.is_active and r.paid_cycles >= PAID_CYCLES_TO_QUALIFY


def permanent_25_locked(founder_since: date, referrals: list[Referred]) -> bool:
    """True if the founder had 25 qualified coaches within the 90-day window."""
    deadline = founder_since + timedelta(days=QUALIFY_WINDOW_DAYS)
    hits = [r for r in referrals
            if r.paid_cycles >= PAID_CYCLES_TO_QUALIFY
            and r.qualified_on is not None and r.qualified_on <= deadline]
    return len(hits) >= 25


@dataclass(frozen=True)
class CommissionResult:
    qualified_count: int
    rate: Decimal
    base_sar: Decimal
    amount_sar: Decimal
    locked_25: bool


def founder_commission(founder_since: date, referrals: list[Referred],
                       referred_revenue_sar: Decimal) -> CommissionResult:
    """Commission on the referred coaches' subscription revenue (before VAT)."""
    q = sum(1 for r in referrals if is_qualified(r))
    locked = permanent_25_locked(founder_since, referrals)
    rate = Decimal("0.25") if locked else commission_rate(q)
    return CommissionResult(q, rate, _money(referred_revenue_sar),
                            _money(referred_revenue_sar * rate), locked)
