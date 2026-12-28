import pytest

from app import api
from app.validators import ValidationError, is_valid_email, normalize_tag, validate_note


@pytest.fixture(autouse=True)
def _fresh():
    api.reset()
    yield
    api.reset()


def test_create_minimal_note():
    note = api.create_note({"title": "Buy milk", "owner": "Ann@Example.com"})
    assert note == {
        "id": 1,
        "title": "Buy milk",
        "owner": "ann@example.com",
        "tags": [],
        "priority": "medium",
        "body": "",
    }


def test_tags_are_normalised_and_deduped():
    note = api.create_note(
        {"title": "Plan trip", "owner": "a@b.co", "tags": [" Work ", "work", "TRAVEL"]}
    )
    assert note["tags"] == ["work", "travel"]


def test_invalid_title_reports_field():
    with pytest.raises(ValidationError) as err:
        validate_note({"title": "x", "owner": "a@b.co"})
    assert err.value.field == "title"
    assert err.value.message == "must be 3-120 characters"


def test_due_date_is_kept_only_when_given():
    note = validate_note({"title": "Pay rent", "owner": "a@b.co", "due": "2024-02-29"})
    assert note["due"] == "2024-02-29"
    assert "due" not in validate_note({"title": "Pay rent", "owner": "a@b.co"})


def test_search_matches_title_body_and_tags():
    api.create_note({"title": "Buy milk", "owner": "a@b.co", "tags": ["groceries"]})
    api.create_note({"title": "Read book", "owner": "a@b.co", "body": "about groceries"})
    api.create_note({"title": "Call mum", "owner": "a@b.co"})
    assert [n["title"] for n in api.search("groc")] == ["Buy milk", "Read book"]


def test_public_helpers():
    assert normalize_tag("  Work ") == "work"
    assert is_valid_email("A@B.co") is True
    assert is_valid_email("nope") is False
