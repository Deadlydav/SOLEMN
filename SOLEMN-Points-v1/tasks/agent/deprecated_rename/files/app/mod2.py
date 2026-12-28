from lib.net import fetch_json

def run2():
    data = fetch_json("http://svc/2", 3)
    return data.get("v", 2)
