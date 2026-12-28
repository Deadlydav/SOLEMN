def parse(text):
    out, section = {}, None
    for line in text.splitlines():
        line = line.strip()
        if not line:
            continue
        if line.startswith("["):
            section = line[1:-1]
            out[section] = {}
            continue
        k, v = line.split("=")
        out[section][k.strip()] = v.strip()
    return out
