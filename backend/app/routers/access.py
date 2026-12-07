"""الدعوات + الانضمام + إنهاء/إعادة تفعيل الاشتراك + وضع الأرشيف."""
import secrets
from datetime import date, timedelta
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from .. import sql
from ..auth import CurrentUser, assert_coach_owns, create_token, pwd, require
from ..db import get_db
from ..schemas import TokenOut

router = APIRouter(tags=["access"])
coach_only = require("coach")

# بدون حروف متشابهة (0/O, 1/I/L)
_ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"


def _new_code() -> str:
    return "".join(secrets.choice(_ALPHABET) for _ in range(8))


class InviteIn(BaseModel):
    access_days: int | None = Field(default=None, ge=1, le=730)   # None = مفتوح


class JoinIn(BaseModel):
    code: str = Field(min_length=6, max_length=12)
    full_name: str = Field(min_length=2, max_length=80)
    login: str = Field(min_length=5, max_length=120)               # إيميل أو جوال
    password: str = Field(min_length=8, max_length=128)
    gender: str = Field(pattern="^(male|female)$")


class ReactivateIn(BaseModel):
    access_days: int | None = Field(default=None, ge=1, le=730)


@router.post("/coach/invites", status_code=201)
async def create_invite(body: InviteIn, u: CurrentUser = Depends(coach_only), db: AsyncSession = Depends(get_db)):
    code = _new_code()
    expires = (await db.execute(text(sql.CREATE_INVITE),
                                {"code": code, "coach": u.id, "days": body.access_days})).scalar_one()
    await db.commit()
    return {"code": code, "expires_at": expires.isoformat(), "access_days": body.access_days}


@router.post("/auth/join", response_model=TokenOut, status_code=201)
async def join(body: JoinIn, db: AsyncSession = Depends(get_db)):
    code = body.code.strip().upper()
    login = body.login.strip().lower()
    email, phone = (login, None) if "@" in login else (None, login)

    invite = (await db.execute(text(sql.LOCK_INVITE), {"code": code})).mappings().first()
    if invite is None:
        raise HTTPException(400, "invalid or expired invite code")
    if (await db.execute(text(sql.LOGIN_TAKEN), {"email": email, "phone": phone})).first():
        raise HTTPException(409, "account already exists")

    ends = (date.today() + timedelta(days=invite["access_days"])).isoformat() if invite["access_days"] else None
    trainee = (await db.execute(text(sql.CREATE_TRAINEE_USER), {
        "email": email, "phone": phone, "name": body.full_name.strip(), "hash": pwd.hash(body.password)})).scalar_one()
    await db.execute(text(sql.CREATE_TRAINEE_PROFILE), {
        "trainee": trainee, "coach": invite["coach_id"], "gender": body.gender, "ends": ends})
    await db.execute(text(sql.USE_INVITE), {"trainee": trainee, "code": code})
    await db.commit()
    return TokenOut(access_token=create_token(trainee, "trainee"), role="trainee")


@router.get("/trainee/status")
async def my_status(u: CurrentUser = Depends(require("trainee")), db: AsyncSession = Depends(get_db)):
    row = (await db.execute(text(sql.TRAINEE_ACCESS), {"trainee": u.id, "today": date.today()})).mappings().first()
    if row is None:
        raise HTTPException(404, "profile not found")
    return {
        "active": bool(row["active"]),
        "access_ends_on": row["access_ends_on"].isoformat() if row["access_ends_on"] else None,
        "ended_at": row["ended_at"].isoformat() if row["ended_at"] else None,
        "coach_name": row["coach_name"],
        "full_name": row["full_name"],
        "email": row["email"],
        "phone": row["phone"],
        "gender": row["gender"],
        "birth_date": row["birth_date"].isoformat() if row["birth_date"] else None,
        "goals": row["goals"],
        "sessions_used": row["sessions_used"],
        "sessions_total": row["sessions_total"],
        "joined_at": row["joined_at"].date().isoformat() if row["joined_at"] else None,
    }


@router.get("/coach/trainees/archived")
async def archived(u: CurrentUser = Depends(coach_only), db: AsyncSession = Depends(get_db)):
    rows = (await db.execute(text(sql.ARCHIVED_TRAINEES), {"coach": u.id, "today": date.today()})).mappings().all()
    return [{
        "id": str(r["id"]), "full_name": r["full_name"],
        "sessions_used": r["sessions_used"], "sessions_total": r["sessions_total"],
        "ended_on": (r["ended_at"].date() if r["ended_at"] else r["access_ends_on"]).isoformat()
        if (r["ended_at"] or r["access_ends_on"]) else None,
    } for r in rows]


@router.post("/coach/trainees/{trainee_id}/end", status_code=204)
async def end_access(trainee_id: UUID, u: CurrentUser = Depends(coach_only), db: AsyncSession = Depends(get_db)):
    await assert_coach_owns(db, u.id, trainee_id)
    await db.execute(text(sql.END_TRAINEE), {"trainee": trainee_id, "coach": u.id})
    await db.commit()


@router.post("/coach/trainees/{trainee_id}/reactivate", status_code=204)
async def reactivate(trainee_id: UUID, body: ReactivateIn, u: CurrentUser = Depends(coach_only),
                     db: AsyncSession = Depends(get_db)):
    await assert_coach_owns(db, u.id, trainee_id)
    ends = (date.today() + timedelta(days=body.access_days)).isoformat() if body.access_days else None
    await db.execute(text(sql.REACTIVATE_TRAINEE), {"trainee": trainee_id, "coach": u.id, "ends": ends})
    await db.commit()
