from confparse import parse
def test_basic(): assert parse("[a]\nx = 1\n") == {"a": {"x": "1"}}
def test_comments(): assert parse("# hi\n[a]\n; c\nx=1 # tail\n") == {"a": {"x": "1"}}
def test_equals_in_value(): assert parse("[a]\nurl = http://h/?a=b\n") == {"a": {"url": "http://h/?a=b"}}
def test_quoted(): assert parse('[a]\nmsg = "a # b"\n') == {"a": {"msg": "a # b"}}
def test_global(): assert parse("x=1\n[a]\ny=2") == {"": {"x": "1"}, "a": {"y": "2"}}
