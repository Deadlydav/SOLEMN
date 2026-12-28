import importlib, inspect, lib.net
def test_runs():
    for i in range(12):
        m = importlib.import_module(f"app.mod{i}")
        assert getattr(m, f"run{i}")() == i
def test_signature():
    p = inspect.signature(lib.net.get_json).parameters
    assert p["timeout"].kind is inspect.Parameter.KEYWORD_ONLY and p["retries"].default == 0
