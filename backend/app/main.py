from fastapi import FastAPI

from .routers import auth_calls, coach, trainee

app = FastAPI(title="FORMA API", version="0.1.0")
app.include_router(auth_calls.router)
app.include_router(coach.router)
app.include_router(trainee.router)


@app.get("/health")
async def health():
    return {"ok": True}
