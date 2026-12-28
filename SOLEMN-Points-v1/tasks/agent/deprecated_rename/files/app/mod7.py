from lib.net import fetch_json

def run7():
    data = fetch_json("http://svc/7", 8)
    return data.get("v", 7)
