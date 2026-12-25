import numpy as np
import pytest

from app import severity
from tests.conftest import BROWN_BGR, encode, leaf_image


def test_green_leaf_is_healthy():
    result = severity.analyze(encode(leaf_image()))
    assert result.leaf_detected
    assert result.severity_percentage == 0
    assert result.severity_level == "healthy"


@pytest.mark.parametrize("columns", [10, 30, 60])
def test_severity_is_the_symptomatic_share(columns):
    result = severity.analyze(encode(leaf_image(columns)))
    assert result.severity_percentage == pytest.approx(columns, abs=1)


def test_soil_away_from_the_leaf_does_not_count():
    image = leaf_image()
    image[170:200, :] = BROWN_BGR
    assert severity.analyze(encode(image)).severity_percentage == 0


def test_no_leaf():
    result = severity.analyze(encode(np.full((100, 100, 3), 255, np.uint8)))
    assert not result.leaf_detected
    assert result.severity_level == "unknown"


@pytest.mark.parametrize(
    ("value", "level"),
    [(0, "healthy"), (3, "low"), (20, "medium"), (50, "high"), (51, "critical")],
)
def test_levels(value, level):
    assert severity.severity_level(value) == level


def test_endpoint(client):
    files = {"file": ("leaf.png", encode(leaf_image(30)), "image/png")}
    response = client.post("/api/v1/severity", files=files)
    assert response.status_code == 200
    assert response.json()["severity_level"] == "high"


def test_endpoint_rejects_other_files(client):
    files = {"file": ("x.png", b"not an image", "image/png")}
    assert client.post("/api/v1/severity", files=files).status_code == 422
    files = {"file": ("x.png", b"", "image/png")}
    assert client.post("/api/v1/severity", files=files).status_code == 422


def test_upload_limit(client, settings_env):
    from app.config import get_settings

    settings_env.setenv("MAX_UPLOAD_MB", "1")
    get_settings.cache_clear()
    files = {"file": ("x.png", b"0" * (1024 * 1024 + 1), "image/png")}
    assert client.post("/api/v1/severity", files=files).status_code == 413
