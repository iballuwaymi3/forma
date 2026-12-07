from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from .. import sql
from ..auth import CurrentUser, assert_trainee_active, create_token, current_user, pwd
from ..config import settings
from ..db import get_db
from ..schemas import CallTokenOut, LoginIn, TokenOut

router = APIRouter(tags=["auth", "calls"])


@router.post("/auth/login", response_model=TokenOut)
async def login(body: LoginIn, db: AsyncSession = Depends(get_db)):
    row = (await db.execute(text(sql.LOGIN), {"login": body.login})).mappings().first()
    if row is None or not row["password_hash"] or not pwd.verify(body.password, row["password_hash"]):
        raise HTTPException(401, "wrong login or password")
    return TokenOut(access_token=create_token(row["id"], row["role"]), role=row["role"])


@router.post("/calls/me/token", response_model=CallTokenOut)
async def my_call_token(u: CurrentUser = Depends(current_user), db: AsyncSession = Depends(get_db)):
    """المتدرب يتصل بكابتنه."""
    if u.role != "trainee":
        raise HTTPException(403, "forbidden")
    return await call_token(u.id, u, db)


@router.post("/calls/{trainee_id}/token", response_model=CallTokenOut)
async def call_token(trainee_id: UUID, u: CurrentUser = Depends(current_user),
                     db: AsyncSession = Depends(get_db)):
    """غرفة LiveKit واحدة لكل (مدرب، متدرب). يدخلها المدرب أو المتدرب نفسه فقط."""
    coach = (await db.execute(text(sql.TRAINEE_COACH), {"trainee": trainee_id})).scalar()
    allowed = (u.role == "trainee" and u.id == trainee_id) or (u.role == "coach" and coach == u.id)
    if coach is None or not allowed:
        raise HTTPException(403, "forbidden")
    await assert_trainee_active(db, trainee_id)
    if not settings.livekit_api_key:
        raise HTTPException(503, "LiveKit not configured")

    from livekit import api  # import here so the server runs without LiveKit configured

    room = f"coach-{coach}-trainee-{trainee_id}"
    token = (api.AccessToken(settings.livekit_api_key, settings.livekit_api_secret)
             .with_identity(str(u.id))
             .with_grants(api.VideoGrants(room_join=True, room=room))
             .to_jwt())
    return CallTokenOut(url=settings.livekit_url, token=token, room=room)
