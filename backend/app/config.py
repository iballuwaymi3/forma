from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = "postgresql+asyncpg://forma:forma@localhost:5432/forma"
    jwt_secret: str = "CHANGE_ME"           # غيّرها في .env قبل أي نشر
    jwt_ttl_minutes: int = 60 * 24 * 7
    livekit_url: str = "wss://your-livekit-host"
    livekit_api_key: str = ""
    livekit_api_secret: str = ""
    gemini_api_key: str = ""
    gemini_model: str = "gemini-2.5-flash"
    storage_dir: str = "storage"          # S3 (الدمام) لاحقاً؛ الحين مجلد محلي
    public_base_url: str = "http://localhost:8000"


settings = Settings()
