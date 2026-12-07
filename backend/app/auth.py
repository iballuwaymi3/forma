"""JWT auth + role checks (RBAC)."""
from datetime import datetime, timedelta, timezone
from uuid import UUID

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from passlib.context import CryptContext
from pydantic import BaseModel
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from .config import settings
from .db import get_db

pwd = CryptContext(schemes=["bcrypt"], deprecated="auto")
bearer = HTTPBearer()


class CurrentUser(BaseModel):
    id: UUID
    role: str


def create_token(user_id: UUID, role: str) -> str:
    exp = datetime.now(timezone.utc) + timedelta(minutes=settings.jwt_ttl_minutes)
    return jwt.encode({"sub": str(user_id), "role": role, "exp": exp},
                      settings.jwt_secret, algorithm="HS256")


async def current_user(cred: HTTPAuthorizationCredentials = Depends(bearer)) -> CurrentUser:
    try:
        p = jwt.decode(cred.credentials, settings.jwt_secret, algorithms=["HS256"])
        return CurrentUser(id=UUID(p["sub"]), role=p["role"])
    except (jwt.PyJWTError, KeyError, ValueError):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "invalid token")


def require(*roles: str):
    async def dep(u: CurrentUser = Depends(current_user)) -> CurrentUser:
        if u.role not in roles:
            raise HTTPException(status.HTTP_403_FORBIDDEN, "forbidden")
        return u
    return dep


async def assert_coach_owns(db: AsyncSession, coach_id: UUID, trainee_id: UUID) -> None:
    """المدرب يشوف متدربينه فقط."""
    row = (await db.execute(
        text("SELECT 1 FROM trainee_profiles WHERE user_id=:t AND coach_id=:c"),
        {"t": trainee_id, "c": coach_id})).first()
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "trainee not found")
