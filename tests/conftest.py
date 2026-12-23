# Shared setup. pytest reads this file by itself before running the tests.
import os

# The tests never use the database in .env, so they can't touch your real items.
# run.sh sets TEST_DATABASE_URL to an empty, temporary database.
os.environ["DATABASE_URL"] = os.environ.get("TEST_DATABASE_URL", "host=no-database.invalid")

import psycopg
import pytest
from fastapi.testclient import TestClient

import main


@pytest.fixture
def client():
    """A pretend browser that calls the API directly, with no server running."""
    return TestClient(main.app)


@pytest.fixture
def empty_db():
    """A fresh, empty items table for each test."""
    with psycopg.connect(os.environ["TEST_DATABASE_URL"]) as conn:
        conn.execute("DROP TABLE IF EXISTS items")
        with open("schema.sql") as f:
            conn.execute(f.read())
