"""Grid-Hard part: 72 held-out single-shot tasks. The model sees the task and every starting file, and answers once with
the full content of each file it changes. The answer is applied over the starting files and the task's check.sh runs
in an offline container (no network, 2 GB, 2 CPUs, 120 s). An answer with no parseable file is a fail.
One JSON per task in <out>/grid/ (skipped when present, so a stopped run resumes)."""
import json, os, re, subprocess, tempfile, time, urllib.request
from pathlib import Path

from . import PROTOCOL

INSTR = ("\n\nReply with the FULL final content of every file you change or create, each one exactly as:\n"
         "### path/relative/to/project\n```\n<entire file content>\n```\nDo not include unchanged files.")


def files_of(d):
    return {str(p.relative_to(d)): p.read_text(errors="replace") for p in sorted(Path(d).rglob("*")) if p.is_file()}


def build_prompt(t):
    fs = files_of(Path(t) / "files")
    listing = "\n\n".join(f"### {p}\n```\n{c}\n```" for p, c in fs.items())
    return (Path(t) / "prompt.txt").read_text().strip() + "\n\nProject files:\n\n" + listing + INSTR, fs


def parse_answer(txt):
    out = {}
    for m in re.finditer(r"^###\s+(\S+)\s*\n```[^\n]*\n(.*?)\n```\s*$", txt, re.S | re.M):
        p = m.group(1).strip("`")
        if not p.startswith("/") and ".." not in p:
            out[p] = m.group(2) + "\n"
    return out


def write_tree(root, files):
    for p, c in files.items():
        f = Path(root) / p
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(c)


def check_body(task_dir):
    """check.sh without its 2-line header (#!/bin/bash, cd /work)."""
    return (Path(task_dir) / "check.sh").read_text().split("\n", 2)[2]


def run_check(files, check, solution=None, image="solemn-points-grid", timeout=180):
    """(rc, last 1500 chars of output) of check.sh on files (+ solution) in an offline container."""
    with tempfile.TemporaryDirectory(prefix="sp-") as td:
        w = Path(td) / "work"; w.mkdir()
        write_tree(w, files)
        if solution:
            write_tree(w, solution)
        (Path(td) / "check.sh").write_text("#!/bin/bash\ncd /work\n" + check + "\n")
        subprocess.run(["chmod", "-R", "a+rwX", td])
        try:
            p = subprocess.run(["docker", "run", "--rm", "--network", "none", "--memory", "2g", "--cpus", "2",
                                "--user", f"{os.getuid()}:{os.getgid()}", "-e", "HOME=/tmp",
                                "-v", f"{w}:/work", "-v", f"{td}/check.sh:/check.sh:ro", image,
                                "timeout", str(PROTOCOL["grid"]["check_timeout_s"]), "bash", "/check.sh"],
                               capture_output=True, text=True, timeout=timeout)
            return p.returncode, (p.stdout + p.stderr)[-1500:]
        except subprocess.TimeoutExpired:
            return 124, "timeout"


def call(url, model, prompt, max_tokens, timeout=1500):
    body = {"model": model, "messages": [{"role": "user", "content": prompt}], "max_tokens": max_tokens}
    req = urllib.request.Request(f"{url}/chat/completions", data=json.dumps(body).encode(), headers={"Content-Type": "application/json"})
    t0 = time.time()
    with urllib.request.urlopen(req, timeout=timeout) as r:
        d = json.loads(r.read().decode().strip())
    m = d["choices"][0]
    msg = m["message"]
    return (msg.get("content") or ""), (msg.get("reasoning") or msg.get("reasoning_content") or ""), m.get("finish_reason"), \
        d.get("usage", {}), time.time() - t0


def one(t, url, model, out, image, max_tokens):
    t = Path(t)
    of = Path(out) / f"{t.name}.json"
    if of.exists():
        return t.name, json.loads(of.read_text())["pass"], "exists"
    prompt, fs = build_prompt(t)
    try:
        content, reasoning, fin, usage, secs = call(url, model, prompt, max_tokens)
    except Exception as e:                       # server/connection error: nothing recorded, a resumed run retries it
        return t.name, False, f"call error {str(e)[:150]}"
    ans = parse_answer(content)
    rc, log = run_check(fs, check_body(t), ans, image=image) if ans else (1, "no files in answer")
    Path(out).mkdir(parents=True, exist_ok=True)
    of.write_text(json.dumps({"id": t.name, "model": model, "reasoning": reasoning, "content": content, "finish_reason": fin,
                              "usage": usage, "secs": round(secs, 1), "files_changed": sorted(ans), "pass": rc == 0,
                              "check_tail": log[-800:]}, indent=1))
    return t.name, rc == 0, f"{fin} out={usage.get('completion_tokens')} {secs:.0f}s"


def run(tasks, ids, out, url, model, image="solemn-points-grid", max_tokens=None):
    tasks, out = Path(tasks), Path(out) / "grid"
    want = [l.strip() for l in open(ids) if l.strip()]
    n = [0, 0]
    for tid in want:
        _, ok, why = one(tasks / tid, url, model, out, image, max_tokens or PROTOCOL["grid"]["max_tokens"])
        n[ok] += 1
        print(f"  {time.strftime('%T')} grid {tid}: {'PASS' if ok else 'fail'} {why}", flush=True)
    return n[1], len(want)


def verify(tasks, ids, image="solemn-points-grid"):
    """Every task must FAIL on its starting files and PASS with its reference solution."""
    bad = []
    for tid in [l.strip() for l in open(ids) if l.strip()]:
        t = Path(tasks) / tid
        fs, body = files_of(t / "files"), check_body(t)
        rc0, _ = run_check(fs, body, image=image)
        rc1, log1 = run_check(fs, body, files_of(t / "solution"), image=image)
        ok = rc0 != 0 and rc1 == 0
        print(f"  grid {tid}: {'ok' if ok else 'BROKEN'} (start rc {rc0}, solution rc {rc1})", flush=True)
        if not ok:
            bad.append((tid, rc0, rc1, log1[-300:]))
    return bad
