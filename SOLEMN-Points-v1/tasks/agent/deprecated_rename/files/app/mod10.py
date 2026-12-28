from lib.net import fetch_json

def run10():
    data = fetch_json("http://svc/10", 11)
    return data.get("v", 10)
