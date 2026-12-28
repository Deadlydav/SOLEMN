from lib.net import fetch_json

def run5():
    data = fetch_json("http://svc/5", 6)
    return data.get("v", 5)
