"""Configuration helpers for pipeline loaders."""

from __future__ import annotations

import os
from dataclasses import dataclass


def require_env(name: str) -> str:
    value = os.environ.get(name)
    if not value:
        raise SystemExit(f"Missing {name} in environment (see .env.example)")
    return value


@dataclass(frozen=True)
class Config:
    bucket: str
    region: str
    endpoint: str
    archive_url: str

    @classmethod
    def from_env(cls, archive_env: str, default_archive_url: str) -> Config:
        region = os.environ.get("S3_REGION", "us-east-1")
        return cls(
            bucket=require_env("S3_BUCKET"),
            region=region,
            endpoint=os.environ.get("S3_ENDPOINT") or f"s3.{region}.amazonaws.com",
            archive_url=os.environ.get(archive_env, default_archive_url).rstrip("/"),
        )
