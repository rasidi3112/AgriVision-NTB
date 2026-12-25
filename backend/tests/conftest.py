import cv2
import numpy as np
import pytest
from fastapi.testclient import TestClient

from app.config import get_settings
from app.main import create_app

GREEN_BGR = (60, 160, 60)
BROWN_BGR = (30, 90, 150)
WHITE_BGR = (255, 255, 255)


def encode(image: np.ndarray) -> bytes:
    ok, data = cv2.imencode(".png", image)
    assert ok
    return data.tobytes()


def leaf_image(sick_columns: int = 0) -> np.ndarray:
    """A 100x100 green leaf on white; the first columns can be brown."""
    image = np.full((200, 200, 3), WHITE_BGR, np.uint8)
    image[50:150, 50:150] = GREEN_BGR
    if sick_columns:
        image[50:150, 50 : 50 + sick_columns] = BROWN_BGR
    return image


@pytest.fixture
def settings_env(monkeypatch, tmp_path):
    """Isolated settings: no real keys and a temporary database."""
    for name in (
        "CUSTOM_VISION_ENDPOINT",
        "CUSTOM_VISION_PREDICTION_KEY",
        "CUSTOM_VISION_PROJECT_ID",
        "CUSTOM_VISION_PUBLISHED_NAME",
        "AZURE_OPENAI_ENDPOINT",
        "AZURE_OPENAI_KEY",
    ):
        monkeypatch.setenv(name, "")
    monkeypatch.setenv("DATABASE_PATH", str(tmp_path / "test.db"))
    get_settings.cache_clear()
    yield monkeypatch
    get_settings.cache_clear()


@pytest.fixture
def client(settings_env):
    with TestClient(create_app()) as test_client:
        yield test_client
