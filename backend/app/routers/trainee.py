from fastapi import APIRouter, Depends
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from .. import sql
from ..auth import CurrentUser, require
from ..db import get_db
from ..schemas import NutritionIn, ReadinessIn

router = APIRouter(prefix="/trainee", tags=["trainee"])
trainee_only = require("trainee")


@router.put("/readiness", status_code=204)
async def log_readiness(body: ReadinessIn, u: CurrentUser = Depends(trainee_only),
                        db: AsyncSession = Depends(get_db)):
    await db.execute(text(sql.UPSERT_READINESS), {
        "t": u.id, "d": body.log_date, "score": body.score, "sleep": body.sleep_hours,
        "hrv": body.hrv_ms, "src": body.source})
    await db.commit()


@router.put("/nutrition", status_code=204)
async def log_nutrition(body: NutritionIn, u: CurrentUser = Depends(trainee_only),
                        db: AsyncSession = Depends(get_db)):
    await db.execute(text(sql.UPSERT_NUTRITION), {
        "t": u.id, "d": body.log_date, "p": body.protein_g, "c": body.carbs_g,
        "f": body.fat_g, "kcal": body.calories, "water": body.water_ml})
    await db.commit()
