"""Entry point, so that `uvicorn main:app` works from the backend folder."""

from app.main import app

__all__ = ["app"]
