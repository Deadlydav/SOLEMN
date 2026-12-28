from lib.net import fetch_json

def run8():
    data = fetch_json("http://svc/8", 9)
    return data.get("v", 8)
