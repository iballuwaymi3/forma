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


settings = Settings()
