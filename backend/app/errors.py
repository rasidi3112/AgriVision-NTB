"""Errors that the API turns into HTTP responses."""


class ServiceNotConfiguredError(RuntimeError):
    """The server has no credentials for this service (HTTP 503)."""


class UpstreamError(RuntimeError):
    """An external service failed or sent an unexpected answer (HTTP 502)."""
