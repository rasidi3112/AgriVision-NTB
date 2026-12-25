"""Settings, read from the environment or from backend/.env."""

from functools import lru_cache
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

BACKEND_DIR = Path(__file__).resolve().parent.parent


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=BACKEND_DIR / ".env", env_file_encoding="utf-8", extra="ignore"
    )

    # Azure Custom Vision (leaf disease classifier)
    custom_vision_endpoint: str = ""
    custom_vision_prediction_key: str = ""
    custom_vision_project_id: str = ""
    custom_vision_published_name: str = ""

    # Azure OpenAI (agronomy consultation)
    azure_openai_endpoint: str = ""
    azure_openai_key: str = ""
    azure_openai_deployment_name: str = "gpt-4o"
    azure_openai_api_version: str = "2024-10-21"

    # Service
    database_path: Path = BACKEND_DIR / "data" / "agrivision.db"
    allowed_origins: str = "*"
    max_upload_mb: int = 8
    ai_requests_per_minute: int = 20
    upstream_timeout_seconds: float = 30.0

    @property
    def vision_configured(self) -> bool:
        return all(
            (
                self.custom_vision_endpoint,
                self.custom_vision_prediction_key,
                self.custom_vision_project_id,
                self.custom_vision_published_name,
            )
        )

    @property
    def openai_configured(self) -> bool:
        return bool(self.azure_openai_endpoint and self.azure_openai_key)

    @property
    def origins(self) -> list[str]:
        return [o.strip() for o in self.allowed_origins.split(",") if o.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
