"""Leaf diagnosis with a Groq vision model.

The model may only choose from the diseases in the app's encyclopedia, so it can
never invent one. It states how sure it is in words. Those words are mapped to a
number for the app, which means that the number is an ordering and not a measured
accuracy.
"""

import base64
import json
from functools import lru_cache
from pathlib import Path

import cv2
import httpx
import numpy as np

from . import groq
from .config import Settings
from .errors import UpstreamError
from .prompts import PROMPTS
from .severity import InvalidImageError

MAX_SIDE = 1024
CERTAINTY = {"low": 0.4, "medium": 0.7, "high": 0.9}
HEALTHY = "healthy"
UNKNOWN = "unknown"


@lru_cache
def _diseases() -> list[dict]:
    path = Path(__file__).with_name("diseases.json")
    return json.loads(path.read_text(encoding="utf-8"))


def candidates(plant: str) -> list[dict]:
    """The diseases of a crop, or every disease when the crop is not known."""
    wanted = plant.strip().lower()
    matches = [
        d for d in _diseases() if wanted and wanted in map(str.lower, d["plants"])
    ]
    return matches or _diseases()


def prepare(image: bytes) -> str:
    """Shrink the photo and encode it again as a JPEG data URL.

    Encoding again also drops the metadata, which can hold the GPS position.
    """
    buffer = np.frombuffer(image, np.uint8)
    pixels = cv2.imdecode(buffer, cv2.IMREAD_COLOR) if buffer.size else None
    if pixels is None:
        raise InvalidImageError("The file is not a readable image")
    height, width = pixels.shape[:2]
    scale = MAX_SIDE / max(height, width)
    if scale < 1:
        size = (max(1, round(width * scale)), max(1, round(height * scale)))
        pixels = cv2.resize(pixels, size, interpolation=cv2.INTER_AREA)
    _, encoded = cv2.imencode(".jpg", pixels, [cv2.IMWRITE_JPEG_QUALITY, 88])
    return "data:image/jpeg;base64," + base64.b64encode(encoded).decode("ascii")


def build_request(image_url: str, plant: str, model: str) -> dict:
    options = candidates(plant)
    listing = "\n".join(f"- {d['id']}: {d['name']} ({d['name_id']})" for d in options)
    prompt = PROMPTS["diagnosis"].format(plant=plant or "not stated", diseases=listing)
    return {
        "model": model,
        "messages": [
            {
                "role": "user",
                "content": [
                    {"type": "text", "text": prompt},
                    {"type": "image_url", "image_url": {"url": image_url}},
                ],
            }
        ],
        "temperature": 0.1,
        "max_completion_tokens": 300,
        "reasoning_effort": "none",
        "response_format": {
            "type": "json_schema",
            "json_schema": {
                "name": "leaf_diagnosis",
                "strict": True,
                "schema": {
                    "type": "object",
                    "properties": {
                        "visible_symptoms": {"type": "string"},
                        "leaf_closeup": {"type": "boolean"},
                        "diagnosis": {
                            "type": "string",
                            "enum": [*(d["id"] for d in options), HEALTHY, UNKNOWN],
                        },
                        "certainty": {"type": "string", "enum": list(CERTAINTY)},
                    },
                    "required": [
                        "visible_symptoms",
                        "leaf_closeup",
                        "diagnosis",
                        "certainty",
                    ],
                    "additionalProperties": False,
                },
            },
        },
    }


async def classify(
    image: bytes, plant: str, settings: Settings, client: httpx.AsyncClient
) -> dict:
    """Return at most one prediction. An empty list means "not clear".

    ``leaf_closeup`` tells the app whether a leaf severity makes sense at all.
    """
    body = build_request(prepare(image), plant, settings.groq_vision_model)
    answer = await groq.complete(body, settings, client)
    try:
        result = json.loads(answer)
        diagnosis = result["diagnosis"]
        probability = CERTAINTY[result["certainty"]]
        closeup = result["leaf_closeup"] is True
    except (KeyError, TypeError, ValueError) as error:
        raise UpstreamError("Groq did not follow the answer format") from error

    if diagnosis == UNKNOWN:
        return {"predictions": [], "leaf_closeup": closeup}
    if diagnosis != HEALTHY and diagnosis not in {d["id"] for d in candidates(plant)}:
        raise UpstreamError("Groq named a disease that is not in the list")
    return {
        "predictions": [{"tag": diagnosis, "probability": probability}],
        "leaf_closeup": closeup,
    }
