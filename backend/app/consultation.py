"""Agronomy consultation through Azure OpenAI."""

from typing import Literal

import httpx
from pydantic import BaseModel, Field

from .config import Settings
from .errors import ServiceNotConfiguredError, UpstreamError

LANGUAGES = {
    "id": "Bahasa Indonesia yang sederhana",
    "en": "simple English",
    "sas": "Bahasa Indonesia sederhana dengan sapaan dan istilah Sasak (Lombok)",
    "smw": "Bahasa Indonesia sederhana dengan sapaan dan istilah Samawa (Sumbawa)",
    "mbj": "Bahasa Indonesia sederhana dengan sapaan dan istilah Mbojo (Bima)",
}

SYSTEM_PROMPT = """\
Kamu adalah asisten agronomi untuk petani di Nusa Tenggara Barat (NTB), Indonesia.
Jawab dalam {language}.

Aturan:
1. Beri langkah praktis yang bisa dilakukan petani dengan bahan yang ada di NTB.
2. Dahulukan pengendalian hama terpadu: sanitasi, varietas tahan, dan cara hayati.
3. Jika menyebut pestisida, sebut bahan aktifnya dan minta petani mengikuti dosis
   serta masa tunggu panen pada label kemasan. Jangan mengarang dosis.
4. Ingatkan alat pelindung diri saat penyemprotan.
5. Katakan dengan jujur bila kamu tidak yakin, dan sarankan menghubungi PPL
   (Penyuluh Pertanian Lapangan) setempat.
6. Tolak dengan sopan pertanyaan di luar pertanian.
"""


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


def build_messages(request: ConsultationRequest) -> list[dict]:
    system = SYSTEM_PROMPT.format(language=LANGUAGES[request.language])
    if request.scan:
        scan = request.scan
        system += f"\nHasil scan petani:\n- Tanaman: {scan.plant}\n"
        system += f"- Dugaan penyakit: {scan.disease or 'belum diketahui'}\n"
        if scan.confidence is not None:
            system += f"- Keyakinan model: {scan.confidence:.0f}%\n"
        if scan.severity is not None:
            system += f"- Bagian daun bergejala: {scan.severity:.0f}%\n"
    return [
        {"role": "system", "content": system},
        *(m.model_dump() for m in request.messages),
    ]


async def consult(
    request: ConsultationRequest, settings: Settings, client: httpx.AsyncClient
) -> str:
    if not settings.openai_configured:
        raise ServiceNotConfiguredError("Consultation is not configured")

    url = (
        f"{settings.azure_openai_endpoint.rstrip('/')}/openai/deployments/"
        f"{settings.azure_openai_deployment_name}/chat/completions"
    )
    try:
        response = await client.post(
            url,
            params={"api-version": settings.azure_openai_api_version},
            headers={"api-key": settings.azure_openai_key},
            json={
                "messages": build_messages(request),
                "temperature": 0.4,
                "max_tokens": 1200,
            },
        )
        response.raise_for_status()
        answer = response.json()["choices"][0]["message"]["content"]
    except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as error:
        raise UpstreamError("Consultation failed") from error

    if not answer or not answer.strip():
        raise UpstreamError("Consultation returned no answer")
    return answer.strip()
