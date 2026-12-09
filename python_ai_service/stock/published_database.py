"""Keep published stock writes separate from the Mac training database."""
from contextlib import contextmanager
from contextvars import ContextVar
from functools import lru_cache
import os

from fastapi import HTTPException
from sqlalchemy import create_engine
from sqlalchemy.engine import make_url
from sqlalchemy.exc import ArgumentError
from sqlalchemy.orm import sessionmaker

_published = ContextVar("published_stock_database", default=False)


@lru_cache(maxsize=1)
def published_session_factory():
    url = os.getenv("PUBLISHED_DB_URL", "").strip()
    if not url:
        raise HTTPException(status_code=503, detail="Published stock database is not configured on this Mac")
    try:
        published_url = make_url(url)
        training_url = make_url(os.environ["DB_URL"])
    except ArgumentError:
        raise HTTPException(status_code=503, detail="Invalid published stock database configuration") from None
    if published_url == training_url:
        raise HTTPException(status_code=503, detail="Published stock database must differ from training database")
    return sessionmaker(bind=create_engine(url, pool_pre_ping=True, pool_recycle=300))


def stock_session(training_factory):
    return (published_session_factory() if _published.get() else training_factory)()


@contextmanager
def published_database():
    # Validate configuration before executing any operation. Never fall back to
    # the training database when the published connection is unavailable.
    published_session_factory()
    token = _published.set(True)
    try:
        yield
    finally:
        _published.reset(token)
