"""Exercises, programs, progress photos, InBody — shared by coach & trainee routers."""
import uuid
from datetime import date
from pathlib import Path
from uuid import UUID

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from .. import sql
from ..auth import CurrentUser, active_trainee, assert_coach_owns, assert_trainee_active, current_user, require
from ..config import settings
from ..db import get_db
from ..schemas import InBodyIn, ProgramItemIn
from .coach import week_start

router = APIRouter(tags=["content"])
coach_only = require("coach")
trainee_only = require("trainee")

MAX_PHOTO_BYTES = 8 * 1024 * 1024


@router.get("/exercises")
async def exercises(_: CurrentUser = Depends(current_user), db: AsyncSession = Depends(get_db)):
    return [dict(r) for r in (await db.execute(text(sql.EXERCISES))).mappings().all()]


async def _program(db: AsyncSession, trainee: UUID):
    today = date.today()
    rows = (await db.execute(text(sql.PROGRAM_ITEMS),
                             {"trainee": trainee, "week": week_start(today), "today": today})).mappings().all()
    return [{**dict(r), "weight_kg": float(r["weight_kg"]) if r["weight_kg"] is not None else None,
             "done": bool(r["done"])} for r in rows]


async def _inbody(db: AsyncSession, trainee: UUID):
    rows = (await db.execute(text(sql.INBODY_LIST), {"trainee": trainee})).mappings().all()
    return [{"scanned_on": r["scanned_on"].isoformat(),
             **{k: float(r[k]) if r[k] is not None else None
                for k in ("weight_kg", "muscle_mass_kg", "body_fat_pct")}} for r in rows]


async def _photos(db: AsyncSession, trainee: UUID):
    rows = (await db.execute(text(sql.PHOTOS_LIST), {"trainee": trainee})).mappings().all()
    return [{"angle": r["angle"], "week_start": r["week_start"].isoformat(),
             "url": f"{settings.public_base_url}/media/{r['storage_key']}"} for r in rows]


# ───────── Coach ─────────
@router.get("/coach/trainees/{trainee_id}/program")
async def coach_program(trainee_id: UUID, u: CurrentUser = Depends(coach_only), db: AsyncSession = Depends(get_db)):
    await assert_coach_owns(db, u.id, trainee_id)
    return await _program(db, trainee_id)


@router.post("/coach/trainees/{trainee_id}/program/items", status_code=201)
async def add_item(trainee_id: UUID, body: ProgramItemIn, u: CurrentUser = Depends(coach_only),
                   db: AsyncSession = Depends(get_db)):
    await assert_coach_owns(db, u.id, trainee_id)
    await assert_trainee_active(db, trainee_id)
    wk = week_start(date.today())
    program = (await db.execute(text(sql.ACTIVE_PROGRAM), {"trainee": trainee_id, "week": wk})).scalar()
    if program is None:
        program = (await db.execute(text(sql.CREATE_PROGRAM), {
            "trainee": trainee_id, "coach": u.id, "title": f"أسبوع {wk.isoformat()}", "week": wk})).scalar_one()
    item_id = (await db.execute(text(sql.INSERT_ITEM), {
        "program": program, "exercise": str(body.exercise_id), "day": body.day_index,
        "sets": body.sets, "reps": body.reps, "weight": body.weight_kg})).scalar_one()
    await db.commit()
    return {"id": item_id}


@router.get("/coach/trainees/{trainee_id}/inbody")
async def coach_inbody(trainee_id: UUID, u: CurrentUser = Depends(coach_only), db: AsyncSession = Depends(get_db)):
    await assert_coach_owns(db, u.id, trainee_id)
    return await _inbody(db, trainee_id)


@router.get("/coach/trainees/{trainee_id}/photos")
async def coach_photos(trainee_id: UUID, u: CurrentUser = Depends(coach_only), db: AsyncSession = Depends(get_db)):
    await assert_coach_owns(db, u.id, trainee_id)
    return await _photos(db, trainee_id)


# ───────── Trainee ─────────
@router.get("/trainee/program")
async def my_program(u: CurrentUser = Depends(trainee_only), db: AsyncSession = Depends(get_db)):
    return await _program(db, u.id)


@router.get("/trainee/targets")
async def my_targets(u: CurrentUser = Depends(trainee_only), db: AsyncSession = Depends(get_db)):
    row = (await db.execute(text(sql.TRAINEE_TARGETS), {"trainee": u.id})).mappings().first()
    if row is None:
        raise HTTPException(404, "profile not found")
    return dict(row)


@router.post("/trainee/inbody", status_code=201)
async def add_inbody(body: InBodyIn, u: CurrentUser = Depends(active_trainee), db: AsyncSession = Depends(get_db)):
    await db.execute(text(sql.INBODY_INSERT), {
        "trainee": u.id, "d": body.scanned_on, "w": body.weight_kg,
        "m": body.muscle_mass_kg, "f": body.body_fat_pct})
    await db.commit()


@router.post("/trainee/photos", status_code=201)
async def upload_photo(angle: str = Form(..., pattern="^(front|side|back)$"),
                       face_blurred: bool = Form(False),
                       file: UploadFile = File(...),
                       u: CurrentUser = Depends(active_trainee), db: AsyncSession = Depends(get_db)):
    data = await file.read(MAX_PHOTO_BYTES + 1)
    if len(data) > MAX_PHOTO_BYTES:
        raise HTTPException(413, "photo too large")
    if not data.startswith(b"\xff\xd8"):
        raise HTTPException(415, "JPEG only")
    key = f"photos/{u.id}/{uuid.uuid4().hex}.jpg"
    path = Path(settings.storage_dir) / key
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    await db.execute(text(sql.PHOTO_UPSERT), {
        "trainee": u.id, "week": week_start(date.today()), "angle": angle,
        "blurred": face_blurred, "key": key})
    await db.commit()
    return {"key": key}
