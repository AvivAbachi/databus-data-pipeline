"""Date helpers for pipeline loaders."""

from __future__ import annotations

from datetime import date, timedelta


def date_range(start: date, end: date) -> list[date]:
    return [start + timedelta(days=offset) for offset in range((end - start).days + 1)]
