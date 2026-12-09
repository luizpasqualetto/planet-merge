"""Entry point for the console deploy (backend/console/): Lambda's inline
placeholder code lives in index.py, so the uploaded zip keeps that name."""

from app import handler  # noqa: F401
