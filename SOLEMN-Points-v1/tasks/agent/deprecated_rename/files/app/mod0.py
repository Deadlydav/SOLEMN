from lib.net import fetch_json

def run0():
    data = fetch_json("http://svc/0", 1)
    return data.get("v", 0)
