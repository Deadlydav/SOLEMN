"""Agent part: OpenCode (CLI coding agent) in a docker sandbox, one task at a time, 6 runs per task.

Each run copies tasks/agent/<t>/files to <out>/agent-runs/<t>/r<i>/work, runs `opencode run --format json` in the agent
image against your OpenAI-compatible server, then runs the task's check.sh in a fresh container with NO network and
the hidden tests mounted at /hidden. One JSON line per run in <out>/agent.jsonl. A run that hits the time limit is a
fail even if its files happen to pass. Finished (task, run) pairs are skipped, so a stopped run resumes.
"""
import json, os, shutil, subprocess, time, urllib.request
from collections import defaultdict
from pathlib import Path

from . import PROTOCOL

PREFIX = ("You are working in /work (a sandbox copy of a small project). Complete the task below autonomously using your tools: "
          "inspect files, run commands, verify your result. Do not ask questions; when done, give a one-line summary.\n\nTask:\n")
PROVIDER = "local"


def opencode_config(base_url, model, ctx, output_tokens):
    """opencode.json: one OpenAI-compatible provider, edit and bash allowed, web fetch denied (the sandbox is offline
    except for the model API)."""
    return {"$schema": "https://opencode.ai/config.json", "share": "disabled", "autoupdate": False,
            "permission": {"edit": "allow", "bash": "allow", "webfetch": "deny"},
            "provider": {PROVIDER: {"npm": "@ai-sdk/openai-compatible", "name": "SOLEMN Points endpoint",
                                    "options": {"baseURL": base_url},
                                    "models": {model: {"tool_call": True, "limit": {"context": ctx, "output": output_tokens}}}}}}


def summary(events_file):
    """Tool calls, tool errors, steps, largest context and output tokens of one run (OpenCode JSON event log)."""
    n_tool = n_err = steps = tin = tout = 0
    tools = defaultdict(int)
    for line in open(events_file, errors="replace"):
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            e = json.loads(line)
        except ValueError:
            continue
        typ, part = e.get("type", ""), e.get("part") or {}
        if typ == "tool_use" or part.get("type") == "tool":
            st = part.get("state") or {}
            if st.get("status") in ("completed", "error"):
                n_tool += 1; tools[part.get("tool", "?")] += 1
                n_err += st.get("status") == "error"
        if typ == "step_finish" or part.get("type") == "step-finish":
            steps += 1
            tk = part.get("tokens") or {}
            tin = max(tin, int(tk.get("input", 0) or 0) + int((tk.get("cache") or {}).get("read", 0) or 0))
            tout += int(tk.get("output", 0) or 0)
        if typ == "error":
            n_err += 1
    return {"tool_calls": n_tool, "tool_errors": n_err, "steps": steps, "max_ctx_tokens": tin, "out_tokens": tout, "tools": dict(tools)}


def results_of(path):
    """One row per (task, run): the last line wins (a re-run never counts twice)."""
    last = {}
    if Path(path).exists():
        for l in open(path):
            r = json.loads(l)
            last[(r["task"], r["run"])] = r
    return list(last.values())


def warm(url, model, timeout=900):
    body = json.dumps({"model": model, "messages": [{"role": "user", "content": "ok"}], "max_tokens": 4}).encode()
    try:
        urllib.request.urlopen(urllib.request.Request(f"{url}/chat/completions", body, {"Content-Type": "application/json"}),
                               timeout=timeout).read()
    except Exception:
        pass


def run_one(tasks, out, task, i, model, image, confdir, timeout):
    t = tasks / task
    d = out / "agent-runs" / task / f"r{i}"
    if d.exists():
        shutil.rmtree(d)
    work = d / "work"
    shutil.copytree(t / "files", work, symlinks=True)
    os.chmod(d, 0o777)
    subprocess.run(["chmod", "-R", "a+rwX", str(work)], check=True)
    prompt = PREFIX + (t / "prompt.txt").read_text()
    meta = json.loads((t / "meta.json").read_text())
    attach = [x for f in meta.get("attach", []) for x in ("-f", f"/work/{f}")]
    name = f"solemn-points-{os.getpid()}-{task}-{i}"
    cmd = ["docker", "run", "--rm", "--name", name, "--add-host", "host.docker.internal:host-gateway",
           "-v", f"{work}:/work", "-v", f"{confdir / 'opencode.json'}:/opt/opencode.json:ro", image, "bash", "-c",
           "mkdir -p ~/.config/opencode && cp -a /opt/opencode-base/. ~/.config/opencode/ && cp /opt/opencode.json ~/.config/opencode/ "
           "&& git config --global --add safe.directory '*'; exec opencode run --format json -m \"$0\" \"$@\"",
           f"{PROVIDER}/{model}", prompt, *attach]
    t0 = time.time()
    with open(d / "events.jsonl", "w") as o, open(d / "stderr.log", "w") as e:
        p = subprocess.Popen(cmd, stdout=o, stderr=e)
        try:
            rc = p.wait(timeout=timeout); timed_out = False
        except subprocess.TimeoutExpired:
            subprocess.run(["docker", "kill", name], capture_output=True); p.wait(); rc = -9; timed_out = True
    secs = time.time() - t0
    hidden = ["-v", f"{t / 'hidden'}:/hidden:ro"] if (t / "hidden").exists() else []
    chk = subprocess.run(["docker", "run", "--rm", "--network", "none", "-v", f"{work}:/work", *hidden,
                          "-v", f"{t / 'check.sh'}:/check.sh:ro", image, "bash", "-c",
                          "git config --global --add safe.directory '*'; bash /check.sh"], capture_output=True, text=True, timeout=300)
    (d / "check.log").write_text(chk.stdout[-4000:] + chk.stderr[-4000:])
    r = {"model": model, "task": task, "run": i, "category": meta["category"], "pass": chk.returncode == 0, "rc": rc,
         "timeout": timed_out, "seconds": round(secs, 1), **summary(d / "events.jsonl"), "ts": time.strftime("%F %T")}
    with open(out / "agent.jsonl", "a") as f:
        f.write(json.dumps(r) + "\n")
    return r


def run(tasks, out, url, model, ctx, agent_url=None, image="solemn-points-agent", runs=None, only=None, timeout=None):
    """All runs of the agent part (run 1 of every task first, so partial results stay comparable)."""
    p = PROTOCOL["agent"]
    runs, timeout = runs or p["runs"], timeout or p["timeout_s"]
    tasks, out = Path(tasks), Path(out)
    (out / "agent-runs").mkdir(parents=True, exist_ok=True)
    base = agent_url or url.replace("127.0.0.1", "host.docker.internal").replace("localhost", "host.docker.internal")
    confdir = out / "opencode"
    confdir.mkdir(exist_ok=True)
    (confdir / "opencode.json").write_text(json.dumps(opencode_config(base, model, ctx, p["output_tokens"]), indent=2))
    names = only or sorted(x.name for x in tasks.iterdir() if x.is_dir())
    done = {(r["task"], r["run"]) for r in results_of(out / "agent.jsonl")}
    warm(url, model)
    for i in range(1, runs + 1):
        for t in names:
            if (t, i) in done:
                continue
            r = run_one(tasks, out, t, i, model, image, confdir, timeout)
            print(f"  {time.strftime('%T')} agent {t} r{i}: {'PASS' if r['pass'] and not r['timeout'] else 'fail'} "
                  f"{r['seconds']:.0f}s tools={r['tool_calls']}{' TIMEOUT' if r['timeout'] else ''}", flush=True)
    rs = results_of(out / "agent.jsonl")
    return sum(bool(r["pass"]) and not r["timeout"] for r in rs), len(rs)
