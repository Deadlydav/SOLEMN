from lib.net import fetch_json

def run11():
    data = fetch_json("http://svc/11", 12)
    return data.get("v", 11)
