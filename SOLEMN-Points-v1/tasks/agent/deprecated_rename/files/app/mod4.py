from lib.net import fetch_json

def run4():
    data = fetch_json("http://svc/4", 5)
    return data.get("v", 4)
