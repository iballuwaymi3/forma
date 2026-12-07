"""Gemini voice assistant for trainees (المساعد الصوتي)."""
from datetime import date

import httpx
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from .. import sql
from ..auth import CurrentUser, active_trainee
from ..config import settings
from ..db import get_db
from ..schemas import AssistantIn
from .content import _program

router = APIRouter(prefix="/ai", tags=["ai"])

SYSTEM = (
    "أنت مساعد تدريب في تطبيق FORMA. جاوب المتدرب بالعربي وباختصار (جملتين إلى ثلاث). "
    "استخدم بيانات يومه المرفقة فقط. لا تعطِ تشخيصاً طبياً؛ إذا ذكر ألماً أو إصابة انصحه يبلّغ الكابتن ويوقف التمرين المؤلم."
)


@router.post("/assistant")
async def assistant(body: AssistantIn, u: CurrentUser = Depends(active_trainee),
                    db: AsyncSession = Depends(get_db)):
    if not settings.gemini_api_key:
        raise HTTPException(503, "Gemini not configured")
    today = date.today()
    readiness = (await db.execute(text(sql.LATEST_READINESS), {"trainee": u.id, "today": today})).scalar()
    targets = (await db.execute(text(sql.TRAINEE_TARGETS), {"trainee": u.id})).mappings().first()
    eaten = (await db.execute(text(sql.TODAY_NUTRITION), {"trainee": u.id, "today": today})).mappings().first()
    today_idx = (today.weekday() + 1) % 7
    items = [i for i in await _program(db, u.id) if i["day_index"] == today_idx]
    context = {
        "readiness_pct": readiness,
        "targets": dict(targets) if targets else None,
        "eaten_today": dict(eaten) if eaten else None,
        "today_exercises": [f"{i['exercise']['name_ar']} {i['sets']}x{i['reps']}" for i in items],
    }
    payload = {
        "system_instruction": {"parts": [{"text": SYSTEM}]},
        "contents": [{"role": "user", "parts": [{"text": f"بيانات اليوم: {context}\n\nالسؤال: {body.question}"}]}],
    }
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{settings.gemini_model}:generateContent"
    async with httpx.AsyncClient(timeout=30) as client:
        r = await client.post(url, params={"key": settings.gemini_api_key}, json=payload)
    if r.status_code != 200:
        raise HTTPException(502, "assistant unavailable")
    try:
        answer = r.json()["candidates"][0]["content"]["parts"][0]["text"].strip()
    except (KeyError, IndexError, ValueError):
        raise HTTPException(502, "assistant unavailable")
    return {"answer": answer}
