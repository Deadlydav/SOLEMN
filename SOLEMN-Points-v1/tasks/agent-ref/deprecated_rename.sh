python3 - <<'P'
import re, pathlib
n = pathlib.Path("lib/net.py"); s = n.read_text().replace("def fetch_json(url, timeout):", "def get_json(url, *, timeout=10, retries=0):"); n.write_text(s)
for f in pathlib.Path("app").glob("mod*.py"):
    s = f.read_text().replace("fetch_json", "get_json"); s = re.sub(r'get_json\(("[^"]+"), (\d+)\)', r'get_json(\1, timeout=\2)', s); f.write_text(s)
P
