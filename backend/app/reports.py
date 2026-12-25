"""Anonymous scan reports and the outbreak areas computed from them.

A report has no name, phone number, photo or exact position. Coordinates are
rounded to 0.01 degree (about 1 km) before they are stored.
"""

import sqlite3
from collections import defaultdict
from collections.abc import Iterator
from contextlib import contextmanager
from datetime import UTC, datetime, timedelta
from pathlib import Path

from pydantic import AwareDatetime, BaseModel, Field

GRID_DEGREES = 0.1  # about 11 km: neighbouring villages share a cell
FUTURE_TOLERANCE = timedelta(days=1)

# Nusa Tenggara Barat, with a small margin
NTB_LATITUDE = (-9.2, -8.0)
NTB_LONGITUDE = (115.7, 119.4)

SCHEMA = """
CREATE TABLE IF NOT EXISTS reports (
    id TEXT PRIMARY KEY,
    scanned_at TEXT NOT NULL,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    plant TEXT NOT NULL,
    disease_id TEXT NOT NULL,
    disease_name TEXT NOT NULL,
    confidence REAL NOT NULL,
    severity REAL NOT NULL
);
CREATE INDEX IF NOT EXISTS reports_scanned_at ON reports (scanned_at);
"""


class ScanReport(BaseModel):
    id: str = Field(min_length=8, max_length=64, pattern=r"^[A-Za-z0-9-]+$")
    scanned_at: AwareDatetime
    latitude: float = Field(ge=NTB_LATITUDE[0], le=NTB_LATITUDE[1])
    longitude: float = Field(ge=NTB_LONGITUDE[0], le=NTB_LONGITUDE[1])
    plant: str = Field(min_length=1, max_length=60)
    disease_id: str = Field(min_length=1, max_length=80)
    disease_name: str = Field(min_length=1, max_length=120)
    confidence: float = Field(ge=0, le=100)
    severity: float = Field(ge=0, le=100)


class ReportStore:
    def __init__(self, path: Path) -> None:
        self._path = path
        path.parent.mkdir(parents=True, exist_ok=True)
        with self._connect() as db:
            db.executescript(SCHEMA)

    @contextmanager
    def _connect(self) -> Iterator[sqlite3.Connection]:
        db = sqlite3.connect(self._path)
        db.row_factory = sqlite3.Row
        try:
            with db:
                yield db
        finally:
            db.close()

    def add(self, report: ScanReport) -> bool:
        """Store a report. Return False when it was already stored."""
        with self._connect() as db:
            cursor = db.execute(
                "INSERT OR IGNORE INTO reports VALUES (?,?,?,?,?,?,?,?,?)",
                (
                    report.id,
                    report.scanned_at.astimezone(UTC).isoformat(),
                    round(report.latitude, 2),
                    round(report.longitude, 2),
                    report.plant,
                    report.disease_id,
                    report.disease_name,
                    report.confidence,
                    report.severity,
                ),
            )
            return cursor.rowcount == 1

    def since(self, start: datetime) -> list[sqlite3.Row]:
        with self._connect() as db:
            return db.execute(
                "SELECT * FROM reports WHERE scanned_at >= ? ORDER BY scanned_at",
                (start.astimezone(UTC).isoformat(),),
            ).fetchall()


def outbreak_status(recent: int, earlier: int, severity: float) -> str:
    """Compare the newest half of the period with the half before it."""
    if recent == 0:
        return "contained"
    if recent >= 10 and severity >= 50:
        return "critical"
    if recent >= 5 and recent > earlier:
        return "spreading"
    if recent + earlier >= 3:
        return "active"
    return "monitoring"


def group_outbreaks(
    rows: list[sqlite3.Row] | list[dict], now: datetime, days: int
) -> list[dict]:
    cells: dict[tuple, list] = defaultdict(list)
    for row in rows:
        cell = (
            round(row["latitude"] / GRID_DEGREES),
            round(row["longitude"] / GRID_DEGREES),
            row["disease_id"],
            row["plant"],
        )
        cells[cell].append(row)

    middle = now - timedelta(days=days / 2)
    outbreaks = []
    for (lat, lng, disease_id, plant), items in cells.items():
        dates = [datetime.fromisoformat(i["scanned_at"]) for i in items]
        severity = sum(i["severity"] for i in items) / len(items)
        recent = sum(d >= middle for d in dates)
        outbreaks.append(
            {
                "id": f"{disease_id}:{plant}:{lat}:{lng}",
                "disease_id": disease_id,
                "disease_name": items[-1]["disease_name"],
                "affected_crop": plant,
                "latitude": round(sum(i["latitude"] for i in items) / len(items), 4),
                "longitude": round(sum(i["longitude"] for i in items) / len(items), 4),
                "report_count": len(items),
                "average_severity": round(severity, 1),
                "first_reported_at": min(dates).isoformat(),
                "last_reported_at": max(dates).isoformat(),
                "status": outbreak_status(recent, len(items) - recent, severity),
            }
        )
    return sorted(outbreaks, key=lambda o: o["report_count"], reverse=True)
