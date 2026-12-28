from lib.net import fetch_json

def run1():
    data = fetch_json("http://svc/1", 2)
    return data.get("v", 1)
