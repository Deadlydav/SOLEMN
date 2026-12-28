from lib.net import fetch_json

def run3():
    data = fetch_json("http://svc/3", 4)
    return data.get("v", 3)
