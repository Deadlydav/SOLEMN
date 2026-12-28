import json
_FAKE = {}

def fetch_json(url, timeout):
    if timeout <= 0:
        raise ValueError("timeout")
    return json.loads(_FAKE.get(url, "{}"))
