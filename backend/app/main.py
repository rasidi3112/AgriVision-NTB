"""FastAPI application."""

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from datetime import UTC, datetime, timedelta

import httpx
from fastapi import (
    Depends,
    FastAPI,
    File,
    Form,
    HTTPException,
    Query,
    Request,
    Response,
    UploadFile,
    status,
)
from fastapi.concurrency import run_in_threadpool
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from . import __version__, consultation, reports, severity, vision
from .config import get_settings
from .errors import BusyError, ServiceNotConfiguredError, UpstreamError
from .ratelimit import RateLimiter, limit_ai_requests
from .uploads import read_image


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncIterator[None]:
    settings = get_settings()
    app.state.store = reports.ReportStore(settings.database_path)
    async with httpx.AsyncClient(timeout=settings.upstream_timeout_seconds) as client:
        app.state.http = client
        yield


def create_app() -> FastAPI:
    app = FastAPI(title="AgriVision NTB API", version=__version__, lifespan=lifespan)
    app.state.limiter = RateLimiter()

    # The API uses no cookies, so credentials stay off: browsers reject a
    # wildcard origin combined with credentials.
    app.add_middleware(
        CORSMiddleware,
        allow_origins=get_settings().origins,
        allow_credentials=False,
        allow_methods=["GET", "POST"],
        allow_headers=["*"],
    )

    @app.exception_handler(ServiceNotConfiguredError)
    async def not_configured(_: Request, error: ServiceNotConfiguredError):
        return JSONResponse({"detail": str(error)}, status.HTTP_503_SERVICE_UNAVAILABLE)

    @app.exception_handler(BusyError)
    async def busy(_: Request, error: BusyError):
        return JSONResponse({"detail": str(error)}, status.HTTP_429_TOO_MANY_REQUESTS)

    @app.exception_handler(severity.InvalidImageError)
    async def invalid_image(_: Request, error: severity.InvalidImageError):
        return JSONResponse(
            {"detail": str(error)}, status.HTTP_422_UNPROCESSABLE_CONTENT
        )

    @app.exception_handler(UpstreamError)
    async def upstream_failed(_: Request, error: UpstreamError):
        return JSONResponse({"detail": str(error)}, status.HTTP_502_BAD_GATEWAY)

    @app.get("/")
    @app.get("/health", tags=["service"])
    def health() -> dict:
        settings = get_settings()
        return {
            "status": "ok",
            "version": __version__,
            "services": {
                "classification": settings.groq_configured,
                "consultation": settings.groq_configured,
            },
        }

    @app.post("/api/v1/severity", tags=["diagnosis"])
    @app.post("/analyze-severity", tags=["diagnosis"], deprecated=True)
    async def analyze_severity(file: UploadFile = File(...)) -> dict:
        data = await read_image(file)
        result = await run_in_threadpool(severity.analyze, data)
        return result.to_dict()

    @app.post(
        "/api/v1/classify",
        tags=["diagnosis"],
        dependencies=[Depends(limit_ai_requests)],
    )
    async def classify(
        request: Request,
        file: UploadFile = File(...),
        plant: str = Form(default="", max_length=60),
    ) -> dict:
        data = await read_image(file)
        predictions = await vision.classify(
            data, plant, get_settings(), request.app.state.http
        )
        return {"predictions": predictions}

    @app.post(
        "/api/v1/consult",
        tags=["consultation"],
        dependencies=[Depends(limit_ai_requests)],
    )
    async def consult(request: Request, body: consultation.ConsultationRequest) -> dict:
        answer = await consultation.consult(
            body, get_settings(), request.app.state.http
        )
        return {"answer": answer}

    @app.post(
        "/api/v1/reports", tags=["outbreaks"], status_code=status.HTTP_201_CREATED
    )
    def add_report(
        request: Request, response: Response, report: reports.ScanReport
    ) -> dict:
        """Store an anonymous scan report. Sending one twice is harmless."""
        if report.scanned_at > datetime.now(UTC) + reports.FUTURE_TOLERANCE:
            raise HTTPException(
                status.HTTP_422_UNPROCESSABLE_CONTENT, "scanned_at is in the future"
            )
        created = request.app.state.store.add(report)
        if not created:
            response.status_code = status.HTTP_200_OK
        return {"id": report.id, "created": created}

    @app.get("/api/v1/outbreaks", tags=["outbreaks"])
    def outbreaks(
        request: Request, days: int = Query(default=30, ge=1, le=365)
    ) -> dict:
        now = datetime.now(UTC)
        rows = request.app.state.store.since(now - timedelta(days=days))
        return {
            "days": days,
            "generated_at": now.isoformat(),
            "outbreaks": reports.group_outbreaks(rows, now, days),
        }

    return app


app = create_app()
