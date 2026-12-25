"""Prompts, shared with the app as assets/ai/prompts.json (a test compares them)."""

import json
from pathlib import Path

PROMPTS: dict = json.loads(
    Path(__file__).with_name("prompts.json").read_text(encoding="utf-8")
)
