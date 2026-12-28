"""Runtime configuration for the notes REST API."""

import os

# The deploy script imports these directly, so keep them as module constants.
DB_PATH = os.environ.get("NOTES_DB_PATH", "notes.db")
DB_PASSWORD = os.environ.get("NOTES_DB_PASSWORD", "")
API_SIGNING_KEY = os.environ.get("NOTES_API_SIGNING_KEY", "")
