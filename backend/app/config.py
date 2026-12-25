"""Settings, read from the environment or from backend/.env."""

from functools import lru_cache
from pathlib import Path

from pydantic import SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict

BACKEND_DIR = Path(__file__).resolve().parent.parent


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=BACKEND_DIR / ".env", env_file_encoding="utf-8", extra="ignore"
    )

    # Groq: one key for the diagnosis and the consultation
    groq_api_key: SecretStr = SecretStr("")
    groq_vision_model: str = "qwen/qwen3.8-27b"
    groq_chat_model: str = "openai/gpt-oss-120b"
    groq_base_url: str = "https://api.groq.com/openai/v1"

    # Service
    database_path: Path = BACKEND_DIR / "data" / "agrivision.db"
    allowed_origins: str = "*"
    max_upload_mb: int = 8
    ai_requests_per_minute: int = 20
    upstream_timeout_seconds: float = 30.0

    @property
    def groq_configured(self) -> bool:
        return bool(self.groq_api_key.get_secret_value().strip())

    @property
    def origins(self) -> list[str]:
        return [o.strip() for o in self.allowed_origins.split(",") if o.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
