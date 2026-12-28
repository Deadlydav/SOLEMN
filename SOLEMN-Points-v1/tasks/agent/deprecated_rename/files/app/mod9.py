from lib.net import fetch_json

def run9():
    data = fetch_json("http://svc/9", 10)
    return data.get("v", 9)
