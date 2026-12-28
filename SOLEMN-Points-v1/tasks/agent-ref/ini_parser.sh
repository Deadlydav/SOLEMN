cat > confparse.py <<'P'
def _strip_comment(v):
    q = None
    for i, ch in enumerate(v):
        if ch in "\"'" and q in (None, ch): q = None if q else ch
        elif ch == "#" and not q: return v[:i]
    return v
def parse(text):
    out, section = {}, ""
    for line in text.splitlines():
        line = line.strip()
        if not line or line[0] in "#;": continue
        if line.startswith("["): section = line[1:line.index("]")]; out.setdefault(section, {}); continue
        k, v = line.split("=", 1)
        v = _strip_comment(v).strip()
        if len(v) >= 2 and v[0] == v[-1] and v[0] in "\"'": v = v[1:-1]
        out.setdefault(section, {})[k.strip()] = v
    return out
P
