"""SOLEMN Points v1 command line.

  python -m solemn_points build                     build the three docker images (agent, grid, evalplus)
  python -m solemn_points verify                    every task fails as given and passes with its reference solution
  python -m solemn_points run --url http://127.0.0.1:8080/v1 --model NAME --out results/NAME [--ctx 32768]
  python -m solemn_points score results/*           points, 95% intervals, paired comparison with the leader

The model runs on YOUR OpenAI-compatible server (llama.cpp, vLLM, ...). For the published settings, start llama.cpp
with --jinja --reasoning-budget 4096 --reasoning-budget-message " Okay, I have thought about this enough. Time to
write the final solution." and make it listen where docker containers can reach it (e.g. --host 0.0.0.0): the agent
sandbox calls it as host.docker.internal.
"""
import argparse, json, shutil, subprocess, sys, tempfile, time
from pathlib import Path

from . import CANARY, PROTOCOL, __version__, agent, grid, humaneval, score

ROOT = Path(__file__).resolve().parents[1]
TASKS = ROOT / "tasks"
IMAGES = {"agent": "solemn-points-agent", "grid": "solemn-points-grid", "evalplus": "solemn-points-evalplus"}


def cmd_build(a):
    d = ROOT / "docker"
    for name, df in (("grid", "grid.Dockerfile"), ("agent", "agent.Dockerfile"), ("evalplus", "evalplus.Dockerfile")):
        print(f"== building {IMAGES[name]}", flush=True)
        subprocess.run(["docker", "build", "-t", IMAGES[name], "-f", str(d / df), str(d)], check=True)


def verify_agent(image):
    bad = []
    for t in sorted(p for p in (TASKS / "agent").iterdir() if p.is_dir()):
        ref = TASKS / "agent-ref" / f"{t.name}.sh"
        rcs = []
        for apply_ref in (False, True):
            with tempfile.TemporaryDirectory(prefix="sp-") as td:
                work = Path(td) / "work"
                shutil.copytree(t / "files", work, symlinks=True)
                subprocess.run(["chmod", "-R", "a+rwX", td])
                hidden = ["-v", f"{t / 'hidden'}:/hidden:ro"] if (t / "hidden").exists() else []
                pre = f"cd /work && bash /ref.sh >/dev/null 2>&1; " if apply_ref else ""
                p = subprocess.run(["docker", "run", "--rm", "--network", "none", "-v", f"{work}:/work", *hidden,
                                    "-v", f"{t / 'check.sh'}:/check.sh:ro", "-v", f"{ref}:/ref.sh:ro", image, "bash", "-c",
                                    f"git config --global --add safe.directory '*'; {pre}bash /check.sh >/dev/null 2>&1"],
                                   capture_output=True, text=True, timeout=600)
                rcs.append(p.returncode)
        ok = rcs[0] != 0 and rcs[1] == 0
        print(f"  agent {t.name}: {'ok' if ok else 'BROKEN'} (start rc {rcs[0]}, reference rc {rcs[1]})", flush=True)
        if not ok:
            bad.append(t.name)
    return bad


def cmd_verify(a):
    bad = verify_agent(IMAGES["agent"]) + [b[0] for b in grid.verify(TASKS / "grid", TASKS / "grid_ids.txt", IMAGES["grid"])]
    print("all tasks verified" if not bad else f"BROKEN: {bad}")
    sys.exit(1 if bad else 0)


def cmd_run(a):
    out = Path(a.out); out.mkdir(parents=True, exist_ok=True)
    url = a.url.rstrip("/")
    tests = a.tests.split(",")
    (out / "meta.json").write_text(json.dumps({"name": a.name or a.model, "model": a.model, "url": url, "tests": tests,
                                               "ctx": a.ctx, "started": time.strftime("%F %T"), "solemn_points": __version__,
                                               "protocol": PROTOCOL, "canary": CANARY}, indent=1))
    if "humaneval" in tests:
        base, plus, empty = humaneval.run(url, a.model, out, IMAGES["evalplus"])
        print(f"HumanEval+ base {base} plus {plus} (empty answers {empty})", flush=True)
    if "agent" in tests:
        ok, n = agent.run(TASKS / "agent", out, url, a.model, a.ctx, a.agent_url, IMAGES["agent"], runs=a.runs)
        print(f"Agent {ok}/{n}", flush=True)
    if "grid" in tests:
        ok, n = grid.run(TASKS / "grid", TASKS / "grid_ids.txt", out, url, a.model, IMAGES["grid"])
        print(f"Grid-Hard {ok}/{n}", flush=True)
    cmd_score(argparse.Namespace(dirs=[str(out)], json=None))


def cmd_score(a):
    ids = [l.strip() for l in open(getattr(a, "grid_ids", None) or TASKS / "grid_ids.txt") if l.strip()]
    tasks = set(a.agent_tasks.split(",")) if getattr(a, "agent_tasks", None) else None
    rows = score.score(a.dirs, ids, tasks)
    print(score.table(rows, len(ids)))
    if a.json:
        Path(a.json).write_text(json.dumps({"protocol": PROTOCOL["name"], "weights": PROTOCOL["weights"],
                                            "rows": [{k: v for k, v in r.items() if k != "_parts"} for r in rows]}, indent=1))


def main(argv=None):
    ap = argparse.ArgumentParser(prog="python -m solemn_points", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    sp.add_parser("build")
    sp.add_parser("verify")
    r = sp.add_parser("run")
    r.add_argument("--url", required=True, help="OpenAI-compatible base URL, e.g. http://127.0.0.1:8080/v1")
    r.add_argument("--model", required=True, help="model name the server answers to")
    r.add_argument("--out", required=True); r.add_argument("--name", default="", help="display name (default: --model)")
    r.add_argument("--tests", default="humaneval,agent,grid")
    r.add_argument("--ctx", type=int, default=32768, help="context the server gives one request (agent sandbox limit)")
    r.add_argument("--agent-url", default=None, help="URL the agent sandbox uses (default: --url via host.docker.internal)")
    r.add_argument("--runs", type=int, default=None, help="agent runs per task (protocol: 6)")
    s = sp.add_parser("score"); s.add_argument("dirs", nargs="+"); s.add_argument("--json", default=None)
    s.add_argument("--grid-ids", default=None, help="score only these grid tasks (one id per line)")
    s.add_argument("--agent-tasks", default=None, help="score only these agent tasks (comma-separated names)")
    a = ap.parse_args(argv)
    {"build": cmd_build, "verify": cmd_verify, "run": cmd_run, "score": cmd_score}[a.cmd](a)


if __name__ == "__main__":
    main()
