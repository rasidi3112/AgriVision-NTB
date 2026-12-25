"""FastAPI application."""

from fastapi import FastAPI, File, HTTPException, UploadFile, status
from fastapi.middleware.cors import CORSMiddleware

from . import __version__, severity
from .config import get_settings
from .uploads import read_image


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(title="AgriVision NTB API", version=__version__)

    # The API uses no cookies, so credentials stay off: browsers reject a
    # wildcard origin combined with credentials.
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.origins,
        allow_credentials=False,
        allow_methods=["GET", "POST"],
        allow_headers=["*"],
    )

    @app.get("/")
    @app.get("/health", tags=["service"])
    def health() -> dict:
        current = get_settings()
        return {
            "status": "ok",
            "version": __version__,
            "services": {
                "classification": current.vision_configured,
                "consultation": current.openai_configured,
            },
        }

    @app.post("/api/v1/severity", tags=["diagnosis"])
    @app.post("/analyze-severity", tags=["diagnosis"], deprecated=True)
    async def analyze_severity(file: UploadFile = File(...)) -> dict:
        data = await read_image(file)
        try:
            return severity.analyze(data).to_dict()
        except severity.InvalidImageError as error:
            raise HTTPException(
                status.HTTP_422_UNPROCESSABLE_CONTENT, str(error)
            ) from error

    return app


app = create_app()
