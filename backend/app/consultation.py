"""Agronomy consultation with a Groq chat model."""

from typing import Literal

import httpx
from pydantic import BaseModel, Field

from . import groq
from .config import Settings
from .prompts import PROMPTS


class Message(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(min_length=1, max_length=6000)


class ScanContext(BaseModel):
    plant: str = Field(max_length=60)
    disease: str | None = Field(default=None, max_length=120)
    confidence: float | None = Field(default=None, ge=0, le=100)
    severity: float | None = Field(default=None, ge=0, le=100)


class ConsultationRequest(BaseModel):
    messages: list[Message] = Field(min_length=1, max_length=20)
    language: Literal["id", "en", "sas", "smw", "mbj"] = "id"
    scan: ScanContext | None = None
    reference: str | None = Field(default=None, max_length=4000)


def build_messages(request: ConsultationRequest) -> list[dict]:
    system = PROMPTS["consultation"].format(
        language=PROMPTS["languages"][request.language]
    )
    if request.scan:
        scan = request.scan
        system += f"\nHasil scan petani:\n- Tanaman: {scan.plant}\n"
        system += f"- Dugaan penyakit: {scan.disease or 'belum diketahui'}\n"
        if scan.confidence is not None:
            system += f"- Keyakinan dugaan: {scan.confidence:.0f} dari 100\n"
        if scan.severity is not None:
            system += f"- Bagian daun bergejala: {scan.severity:.0f}%\n"
    if request.reference:
        system += PROMPTS["reference"].replace("{reference}", request.reference)
    return [
        {"role": "system", "content": system},
        *(m.model_dump() for m in request.messages),
    ]


async def consult(
    request: ConsultationRequest, settings: Settings, client: httpx.AsyncClient
) -> str:
    return await groq.complete(
        {
            "model": settings.groq_chat_model,
            "messages": build_messages(request),
            "temperature": 0.4,
            "max_completion_tokens": 2000,
            "reasoning_effort": "low",
            "include_reasoning": False,
        },
        settings,
        client,
    )
