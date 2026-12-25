"""Client for the Groq chat completions API."""

import asyncio

import httpx

from .config import Settings
from .errors import BusyError, ServiceNotConfiguredError, UpstreamError

MAX_WAIT_SECONDS = 10


async def _post(client: httpx.AsyncClient, url: str, **options) -> httpx.Response:
    """Post once more when Groq asks for a short pause (HTTP 429)."""
    response = await client.post(url, **options)
    if response.status_code == 429:
        try:
            wait = float(response.headers.get("retry-after", ""))
        except ValueError:
            return response
        if 0 <= wait <= MAX_WAIT_SECONDS:
            await asyncio.sleep(wait)
            response = await client.post(url, **options)
    return response


async def complete(body: dict, settings: Settings, client: httpx.AsyncClient) -> str:
    """Send one chat completion and return the text of the answer."""
    if not settings.groq_configured:
        raise ServiceNotConfiguredError("GROQ_API_KEY is not set on the server")
    try:
        response = await _post(
            client,
            f"{settings.groq_base_url.rstrip('/')}/chat/completions",
            headers={
                "Authorization": f"Bearer {settings.groq_api_key.get_secret_value()}"
            },
            json=body,
        )
        if response.status_code == 429:
            raise BusyError("The Groq usage limit is reached, try again later")
        response.raise_for_status()
        answer = response.json()["choices"][0]["message"]["content"]
    except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as error:
        raise UpstreamError("Groq did not give a usable answer") from error

    if not isinstance(answer, str) or not answer.strip():
        raise UpstreamError("Groq returned an empty answer")
    return answer.strip()
