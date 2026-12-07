from pathlib import Path

from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles

from .config import settings
from .routers import access, ai, auth_calls, coach, content, trainee

app = FastAPI(title="FORMA API", version="0.2.0")
app.include_router(auth_calls.router)
app.include_router(coach.router)
app.include_router(trainee.router)
app.include_router(content.router)
app.include_router(ai.router)
app.include_router(access.router)

# صور التطور (مؤقتاً من مجلد محلي؛ في الإنتاج: تخزين مشفّر S3 في الدمام مع روابط موقّعة)
Path(settings.storage_dir).mkdir(parents=True, exist_ok=True)
app.mount("/media", StaticFiles(directory=settings.storage_dir), name="media")


@app.get("/health")
async def health():
    return {"ok": True}
