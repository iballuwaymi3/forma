import json
from datetime import date, timedelta
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from .. import sql
from ..auth import CurrentUser, assert_coach_owns, assert_trainee_active, require
from ..db import get_db
from ..engines import billing, deload, muscle
from ..schemas import (CoachDashboard, CommissionOut, DeloadChangeOut, InvoicePreview,
                       MuscleOut, TraineeCard)

router = APIRouter(prefix="/coach", tags=["coach"])
coach_only = require("coach")


def week_start(d: date) -> date:
    """بداية الأسبوع = الأحد."""
    return d - timedelta(days=(d.weekday() + 1) % 7)


@router.get("/dashboard", response_model=CoachDashboard)
async def dashboard(u: CurrentUser = Depends(coach_only), db: AsyncSession = Depends(get_db)):
    rows = (await db.execute(text(sql.COACH_TRAINEES),
                             {"coach": u.id, "today": date.today()})).mappings().all()
    cards = [TraineeCard(
        id=r["id"], full_name=r["full_name"], readiness=r["readiness"],
        band=deload.readiness_band(r["readiness"]) if r["readiness"] is not None else None,
        sessions_used=r["sessions_used"], sessions_total=r["sessions_total"],
        nutrition_week_pct=round(r["ok_days"] * 100 / 7),
        has_active_injury=r["has_injury"]) for r in rows]
    return CoachDashboard(active_trainees=len(cards),
                          estimated_invoice_sar=billing.monthly_fee(len(cards)),
                          trainees=cards)


async def _week_items(db, trainee: UUID, week: date):
    return (await db.execute(text(sql.WEEK_ITEMS), {"trainee": trainee, "week": week})).mappings().all()


@router.get("/trainees/{trainee_id}/muscles", response_model=list[MuscleOut])
async def muscle_analysis(trainee_id: UUID, week: date | None = None,
                          u: CurrentUser = Depends(coach_only), db: AsyncSession = Depends(get_db)):
    await assert_coach_owns(db, u.id, trainee_id)
    rows = await _week_items(db, trainee_id, week or week_start(date.today()))
    result = muscle.analyze(muscle.WorkItem(r["sets"], tuple(r["primary_muscles"]),
                                            tuple(r["secondary_muscles"])) for r in rows)
    return [MuscleOut(muscle=m.muscle, direct=m.direct, indirect=m.indirect,
                      effective=m.effective, status=m.status.value,
                      overlap_warning=m.overlap_warning, messages_ar=m.messages_ar)
            for m in result.values()]


@router.post("/trainees/{trainee_id}/auto-deload", response_model=list[DeloadChangeOut])
async def auto_deload(trainee_id: UUID, apply: bool = False,
                      u: CurrentUser = Depends(coach_only), db: AsyncSession = Depends(get_db)):
    """apply=false يعرض المعاينة فقط، apply=true ينفّذ ويسجّل في program_changes."""
    await assert_coach_owns(db, u.id, trainee_id)
    wk, today = week_start(date.today()), date.today()
    rows = await _week_items(db, trainee_id, wk)
    score = (await db.execute(text(sql.LATEST_READINESS),
                              {"trainee": trainee_id, "today": today})).scalar()
    injured = set((await db.execute(text(sql.ACTIVE_INJURED_MUSCLES),
                                    {"trainee": trainee_id})).scalars().all())
    items = [deload.PlanItem(r["item_id"], r["sets"],
                             float(r["weight_kg"]) if r["weight_kg"] is not None else None,
                             tuple(r["primary_muscles"])) for r in rows]
    changes = deload.auto_deload(items, score, injured)

    if apply and changes:
        await assert_trainee_active(db, trainee_id)
        program = (await db.execute(text(sql.ACTIVE_PROGRAM),
                                    {"trainee": trainee_id, "week": wk})).scalar()
        if program is None:
            raise HTTPException(404, "no active program this week")
        for c in changes:
            await db.execute(text(sql.UPDATE_ITEM),
                             {"sets": c.after.sets, "weight": c.after.weight_kg, "id": c.item_id})
        await db.execute(text(sql.LOG_CHANGE), {
            "program": program, "by": u.id, "reason": "auto_deload",
            "before": json.dumps([c.before.__dict__ for c in changes]),
            "after": json.dumps([c.after.__dict__ for c in changes])})
        await db.commit()

    return [DeloadChangeOut(item_id=c.item_id, sets_before=c.before.sets, sets_after=c.after.sets,
                            weight_before=c.before.weight_kg, weight_after=c.after.weight_kg,
                            reason=c.reason) for c in changes]


@router.get("/billing/preview", response_model=InvoicePreview)
async def invoice_preview(u: CurrentUser = Depends(coach_only), db: AsyncSession = Depends(get_db)):
    n = (await db.execute(text(sql.COUNT_ACTIVE_TRAINEES), {"coach": u.id, "today": date.today()})).scalar_one()
    amount = billing.monthly_fee(n)
    vat, total = billing.with_vat(amount)
    return InvoicePreview(active_trainees=n, amount_sar=amount, vat_sar=vat, total_sar=total)


@router.get("/commission", response_model=CommissionOut)
async def commission(period_start: date, u: CurrentUser = Depends(coach_only),
                     db: AsyncSession = Depends(get_db)):
    since = (await db.execute(text(sql.FOUNDER_SINCE), {"founder": u.id})).scalar()
    if since is None:
        raise HTTPException(403, "not a founding coach")
    rows = (await db.execute(text(sql.FOUNDER_REFERRALS),
                             {"founder": u.id, "period": period_start})).mappings().all()
    refs = [billing.Referred(r["referred_at"], r["paid_cycles"], r["qualified_at"], r["is_active"])
            for r in rows]
    revenue = sum((r["period_revenue"] for r in rows if r["is_active"]), start=billing.Decimal(0))
    res = billing.founder_commission(since, refs, revenue)
    return CommissionOut(qualified_count=res.qualified_count, rate_pct=res.rate * 100,
                         base_sar=res.base_sar, amount_sar=res.amount_sar, locked_25=res.locked_25)
