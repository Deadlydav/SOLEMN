python3 - <<'P'
import re, json
out=set()
for l in open("events.txt"):
    for a,p in re.findall(r'(?<![\d.])(\d+\.\d+\.\d+\.\d+):(\d+)', l): out.add((a,int(p)))
    for a,p in re.findall(r'from (\d+\.\d+\.\d+\.\d+) port (\d+)', l): out.add((a,int(p)))
    if l.startswith("{"): j=json.loads(l); out.add((j["src"],j["sport"]))
out={(a,p) for a,p in out if all(0<=int(x)<=255 for x in a.split(".")) and 0<p<65536}
open("endpoints.txt","w").write("".join(f"{a}:{p}\n" for a,p in sorted(out,key=lambda x:(tuple(map(int,x[0].split("."))),x[1]))))
P
