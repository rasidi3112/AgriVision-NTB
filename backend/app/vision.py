"""Leaf disease classification through Azure Custom Vision."""

import httpx

from .config import Settings
from .errors import ServiceNotConfiguredError, UpstreamError


async def classify(
    image: bytes, settings: Settings, client: httpx.AsyncClient
) -> list[dict]:
    """Return the predicted tags, most probable first."""
    if not settings.vision_configured:
        raise ServiceNotConfiguredError("Disease classification is not configured")

    url = (
        f"{settings.custom_vision_endpoint.rstrip('/')}/customvision/v3.0/Prediction/"
        f"{settings.custom_vision_project_id}/classify/iterations/"
        f"{settings.custom_vision_published_name}/image"
    )
    try:
        response = await client.post(
            url,
            content=image,
            headers={
                "Prediction-Key": settings.custom_vision_prediction_key,
                "Content-Type": "application/octet-stream",
            },
        )
        response.raise_for_status()
        predictions = [
            {"tag": str(p["tagName"]), "probability": float(p["probability"])}
            for p in response.json()["predictions"]
        ]
    except (httpx.HTTPError, KeyError, TypeError, ValueError) as error:
        raise UpstreamError("Disease classification failed") from error

    return sorted(predictions, key=lambda p: p["probability"], reverse=True)
