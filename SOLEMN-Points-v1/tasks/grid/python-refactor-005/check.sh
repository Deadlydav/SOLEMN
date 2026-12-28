#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

cat > /tmp/test_refactor_hidden.py <<'PY'
import pytest

from app import api
from app.validators import ValidationError, validate_note


@pytest.fixture(autouse=True)
def _fresh():
    api.reset()
    yield
    api.reset()


def test_error_messages_and_ordering():
    with pytest.raises(ValidationError) as e:
        validate_note({"title": "ok title"})
    assert (e.value.field, e.value.message) == ("owner", "required")

    with pytest.raises(ValidationError) as e:
        validate_note({"title": "ok title", "owner": "bad"})
    assert e.value.message == "must be an email address"

    with pytest.raises(ValidationError) as e:
        validate_note({"title": "ok title", "owner": "a@b.co", "tags": "x"})
    assert e.value.message == "must be a list"

    with pytest.raises(ValidationError) as e:
        validate_note({"title": "ok title", "owner": "a@b.co",
                       "tags": ["a", "b", "c", "d", "e", "f"]})
    assert e.value.message == "at most 5 tags"

    with pytest.raises(ValidationError) as e:
        validate_note({"title": "ok title", "owner": "a@b.co", "tags": ["Bad Tag"]})
    assert e.value.message == "invalid tag: bad tag"

    with pytest.raises(ValidationError) as e:
        validate_note({"title": "ok title", "owner": "a@b.co", "due": "2024-13-01"})
    assert e.value.message == "invalid month"

    with pytest.raises(ValidationError) as e:
        validate_note({"title": "ok title", "owner": "a@b.co", "due": "2024-02-30"})
    assert e.value.message == "invalid date"

    with pytest.raises(ValidationError) as e:
        validate_note({"title": "ok title", "owner": "a@b.co", "due": "01-02-2024"})
    assert e.value.message == "must be YYYY-MM-DD"

    with pytest.raises(ValidationError) as e:
        validate_note({"title": "ok title", "owner": "a@b.co", "priority": "urgent"})
    assert e.value.message == "must be low, medium or high"

    with pytest.raises(ValidationError) as e:
        validate_note({"title": "ok title", "owner": "a@b.co", "body": "x" * 2001})
    assert e.value.message == "at most 2000 characters"


def test_title_charset_and_length():
    note = validate_note({"title": "  Hello, world!  ", "owner": "a@b.co"})
    assert note["title"] == "Hello, world!"
    with pytest.raises(ValidationError):
        validate_note({"title": "!nope", "owner": "a@b.co"})
    with pytest.raises(ValidationError):
        validate_note({"title": "a" * 121, "owner": "a@b.co"})


def test_defaults():
    note = validate_note({"title": "Hello", "owner": "a@b.co"})
    assert note["priority"] == "medium"
    assert note["body"] == ""
    assert "due" not in note


def test_tag_limits_and_dedupe():
    note = validate_note({"title": "Hello", "owner": "a@b.co",
                          "tags": ["a" * 20, "b", "b", "c", "d"]})
    assert note["tags"] == ["a" * 20, "b", "c", "d"]
    with pytest.raises(ValidationError):
        validate_note({"title": "Hello", "owner": "a@b.co", "tags": ["a" * 21]})


def test_search_behaviour():
    api.create_note({"title": "Buy MILK", "owner": "a@b.co"})
    assert len(api.search("milk")) == 1
    assert api.search("zzz") == []
    with pytest.raises(ValidationError) as e:
        api.search("a")
    assert e.value.message == "query must be at least 2 characters"


def test_mutations():
    note = api.create_note({"title": "Hello", "owner": "a@b.co"})
    updated = api.update_note(note["id"], {"title": "Hello there", "owner": "a@b.co"})
    assert updated["title"] == "Hello there"
    api.add_tag(note["id"], "  Work ")
    assert api.get_note(note["id"])["tags"] == ["work"]
    api.assign(note["id"], " Ann@Example.COM ")
    assert api.get_note(note["id"])["assignee"] == "ann@example.com"
    with pytest.raises(ValidationError):
        api.assign(note["id"], "nope")
    with pytest.raises(ValidationError):
        api.get_note(999)
PY

PYTHONPATH=/work python3 -m pytest -q tests /tmp/test_refactor_hidden.py

python3 - <<'PY'
import ast
import pathlib
import re

src = pathlib.Path("app/validators.py").read_text()
lines = src.splitlines()
tree = ast.parse(src)

# 1. every regex-looking string literal must appear exactly once (no copy/paste)
strings = [n.value for n in ast.walk(tree)
           if isinstance(n, ast.Constant) and isinstance(n.value, str)]
regexish = [s for s in strings if re.search(r"[\^$*+?\[\]()\\|]", s)]
assert len(regexish) >= 4, f"expected >= 4 regex literals, found {regexish}"
dups = sorted({s for s in regexish if regexish.count(s) > 1})
assert not dups, f"duplicated regex literals: {dups}"

# 2. patterns compiled once, at module level
first_def = next(i for i, l in enumerate(lines) if l.startswith("def "))
compiles = [i for i, l in enumerate(lines) if "re.compile(" in l]
assert len(compiles) >= 4, f"expected >= 4 module-level compiled patterns, got {len(compiles)}"
assert all(i < first_def for i in compiles), "re.compile() must only be used at module level"

# 3. named numeric constants instead of magic numbers
consts = [t.id for n in tree.body if isinstance(n, ast.Assign)
          and isinstance(n.value, ast.Constant) and isinstance(n.value.value, int)
          and all(isinstance(t, ast.Name) and t.id.isupper() for t in n.targets)
          for t in n.targets]
assert len(consts) >= 4, f"expected >= 4 named numeric constants, found {consts}"

# 4. validate_note is a short dispatcher over private helpers
fn = next(n for n in tree.body
          if isinstance(n, ast.FunctionDef) and n.name == "validate_note")
length = fn.end_lineno - fn.lineno + 1
assert length <= 30, f"validate_note is still {length} lines"

helpers = [n.name for n in tree.body
           if isinstance(n, ast.FunctionDef) and n.name.startswith("_")]
assert len(helpers) >= 4, f"expected >= 4 private helpers, found {helpers}"

print("structural checks OK")
PY

