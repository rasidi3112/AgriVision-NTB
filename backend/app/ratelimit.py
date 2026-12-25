"""A small in-memory limiter for the endpoints that cost money.

It counts per client address and per process. Put a shared limiter in front of
the service when it runs with several workers.
"""

import time
from collections import defaultdict, deque

from fastapi import HTTPException, Request, status

from .config import get_settings

WINDOW_SECONDS = 60


class RateLimiter:
    def __init__(self, clock=time.monotonic) -> None:
        self._clock = clock
        self._hits: dict[str, deque[float]] = defaultdict(deque)

    def allow(self, key: str, limit: int) -> bool:
        now = self._clock()
        self._drop_idle(now)
        hits = self._hits[key]
        while hits and now - hits[0] >= WINDOW_SECONDS:
            hits.popleft()
        if len(hits) >= limit:
            return False
        hits.append(now)
        return True

    def _drop_idle(self, now: float) -> None:
        idle = [k for k, h in self._hits.items() if h and now - h[-1] >= WINDOW_SECONDS]
        for key in idle:
            del self._hits[key]


def limit_ai_requests(request: Request) -> None:
    address = request.client.host if request.client else "unknown"
    limiter: RateLimiter = request.app.state.limiter
    if not limiter.allow(address, get_settings().ai_requests_per_minute):
        raise HTTPException(
            status.HTTP_429_TOO_MANY_REQUESTS,
            "Too many requests, try again in a minute",
            headers={"Retry-After": str(WINDOW_SECONDS)},
        )
