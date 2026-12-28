python3 - <<'P'
import json, csv
rows=[(s["site"],r["id"],d["host"],d["type"],d["eol"]) for s in json.load(open("inventory.json")) for r in s["racks"] for d in r["devices"] if d["eol"] and d["eol"]<="2026-12-31"]
w=csv.writer(open("eol.csv","w",newline="")); w.writerow(["site","rack","host","type","eol"]); w.writerows(sorted(rows,key=lambda x:x[2]))
P
