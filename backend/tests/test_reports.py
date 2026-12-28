from datetime import UTC, datetime, timedelta

import pytest

from app.reports import outbreak_status


def report(number: int = 1, **changes) -> dict:
    return {
        "id": f"report-{number:04d}",
        "scanned_at": datetime.now(UTC).isoformat(),
        "latitude": -8.71234,
        "longitude": 116.27891,
        "plant": "Padi",
        "disease_id": "rice_blast",
        "disease_name": "Blas Padi",
        "confidence": 88,
        "severity": 20,
    } | changes


def test_reports_are_grouped_into_outbreaks(client):
    for number in range(3):
        response = client.post("/api/v1/reports", json=report(number, severity=30))
        assert response.status_code == 201
    client.post("/api/v1/reports", json=report(9, disease_id="rice_tungro"))

    outbreaks = client.get("/api/v1/outbreaks").json()["outbreaks"]
    assert [o["report_count"] for o in outbreaks] == [3, 1]
    assert outbreaks[0]["disease_id"] == "rice_blast"
    assert outbreaks[0]["average_severity"] == 30
    assert outbreaks[0]["status"] == "active"


def test_the_exact_position_is_not_stored(client):
    client.post("/api/v1/reports", json=report())
    outbreak = client.get("/api/v1/outbreaks").json()["outbreaks"][0]
    assert (outbreak["latitude"], outbreak["longitude"]) == (-8.71, 116.28)


def test_grouped_coordinates_keep_the_storage_precision(client):
    positions = [(-8.71, 116.27), (-8.72, 116.28), (-8.74, 116.30)]
    for number, (latitude, longitude) in enumerate(positions, start=10):
        client.post(
            "/api/v1/reports",
            json=report(number, latitude=latitude, longitude=longitude),
        )

    outbreak = client.get("/api/v1/outbreaks").json()["outbreaks"][0]
    assert outbreak["latitude"] == round(outbreak["latitude"], 2)
    assert outbreak["longitude"] == round(outbreak["longitude"], 2)


def test_sending_a_report_twice_counts_once(client):
    assert client.post("/api/v1/reports", json=report()).status_code == 201
    again = client.post("/api/v1/reports", json=report())
    assert again.status_code == 200
    assert again.json()["created"] is False
    outbreaks = client.get("/api/v1/outbreaks").json()["outbreaks"]
    assert outbreaks[0]["report_count"] == 1


def test_old_reports_leave_the_map(client):
    old = (datetime.now(UTC) - timedelta(days=40)).isoformat()
    client.post("/api/v1/reports", json=report(scanned_at=old))
    assert client.get("/api/v1/outbreaks?days=30").json()["outbreaks"] == []
    assert len(client.get("/api/v1/outbreaks?days=60").json()["outbreaks"]) == 1


@pytest.mark.parametrize(
    "changes",
    [
        {"latitude": 0, "longitude": 0},
        {"latitude": -6.2, "longitude": 106.8},
        {"severity": 101},
        {"scanned_at": "2026-01-01T00:00:00"},
        {"scanned_at": (datetime.now(UTC) + timedelta(days=3)).isoformat()},
        {"id": "a b"},
    ],
)
def test_invalid_reports_are_rejected(client, changes):
    assert client.post("/api/v1/reports", json=report(**changes)).status_code == 422


@pytest.mark.parametrize(
    ("recent", "earlier", "severity", "expected"),
    [
        (0, 4, 30, "contained"),
        (1, 0, 30, "monitoring"),
        (2, 1, 30, "active"),
        (6, 2, 30, "spreading"),
        (10, 20, 60, "critical"),
    ],
)
def test_status(recent, earlier, severity, expected):
    assert outbreak_status(recent, earlier, severity) == expected
