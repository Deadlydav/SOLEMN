from lib.net import fetch_json

def run6():
    data = fetch_json("http://svc/6", 7)
    return data.get("v", 6)
