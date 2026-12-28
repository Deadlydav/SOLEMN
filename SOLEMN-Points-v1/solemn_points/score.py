"""SOLEMN Points v1 from result folders (one per model: what `run` writes, or the published results/).

  points = 100 x (40 x Agent + 30 x HumanEval+ + 30 x Grid-Hard) / 100

Agent: per-task pass rate over its runs (a run that timed out is a fail), averaged over the 18 tasks. HumanEval+: the
plus tests of the 164 problems. Grid-Hard: the 72 held-out tasks. A model missing a part (or with fewer than 6 agent
runs per task, or not all 164 / 72) is "provisional": its points use the parts it has, rescaled. 95% interval: 2000
bootstrap resamples of the tasks inside each part. Comparisons are PAIRED: one resample of the shared tasks per draw."""
import json
from pathlib import Path

import numpy as np

from . import PROTOCOL, humaneval as HE
from .agent import results_of


def load(out, grid_ids, agent_tasks=None):
    """One model's per-task results; agent_tasks (names) limits the agent part to those tasks (subset scoring)."""
    out = Path(out)
    meta = json.loads((out / "meta.json").read_text()) if (out / "meta.json").exists() else {}
    agent = {}
    for r in results_of(out / "agent.jsonl"):
        if agent_tasks is not None and r["task"] not in agent_tasks:
            continue
        agent.setdefault(r["task"], []).append(float(bool(r["pass"]) and not r.get("timeout")))
    grid = {}
    for tid in grid_ids:
        f = out / "grid" / f"{tid}.json"
        if f.exists():
            grid[tid] = float(bool(json.loads(f.read_text()).get("pass")))
    return {"name": meta.get("name", out.name), "he": HE.per_task(out), "agent": agent, "grid": grid}


def parts_of(m, n_grid):
    need = PROTOCOL["need"]
    runs = min((len(v) for v in m["agent"].values()), default=0)
    return ({"he": m["he"] if len(m["he"]) >= need["he"] else None,
             "agent": {k: float(np.mean(v)) for k, v in m["agent"].items()} if m["agent"] and runs >= need["agent_runs"] else None,
             "grid": m["grid"] if len(m["grid"]) == n_grid else None}, runs)


def points_arr(arrs, W, idx=None):
    tot = wsum = 0.0
    for k, v in arrs.items():
        sel = v if idx is None else v[idx[k]]
        tot += W[k] * sel.mean(); wsum += W[k]
    return 100 * tot / wsum if wsum else float("nan")


def arrays(parts):
    return {k: np.array([d[x] for x in sorted(d)]) for k, d in parts.items() if d is not None}


def paired_diffs(pa, pb, W, B, seed):
    common = {k: sorted(set(pa[k]) & set(pb[k])) for k in W if pa.get(k) and pb.get(k)}
    common = {k: v for k, v in common.items() if v}
    if not common:
        return None, None
    a = {k: np.array([pa[k][t] for t in v]) for k, v in common.items()}
    b = {k: np.array([pb[k][t] for t in v]) for k, v in common.items()}
    rng = np.random.default_rng(seed)
    diffs = []
    for _ in range(B):
        idx = {k: rng.integers(0, len(v), len(v)) for k, v in common.items()}
        diffs.append(points_arr(a, W, idx) - points_arr(b, W, idx))
    return sorted(common), diffs


def score(dirs, grid_ids, agent_tasks=None):
    W, B, seed = PROTOCOL["weights"], PROTOCOL["bootstrap"]["resamples"], PROTOCOL["bootstrap"]["seed"]
    rows = []
    for d in dirs:
        m = load(d, grid_ids, agent_tasks)
        parts, runs = parts_of(m, len(grid_ids))
        if all(v is None for v in parts.values()):
            continue
        arrs = arrays(parts)
        rng = np.random.default_rng(seed)
        bs = [points_arr(arrs, W, {k: rng.integers(0, len(v), len(v)) for k, v in arrs.items()}) for _ in range(B)]
        mean = lambda p: round(float(np.mean(list(parts[p].values()))), 3) if parts[p] else None
        rows.append({"name": m["name"], "points": round(points_arr(arrs, W), 1),
                     "ci": [round(float(np.percentile(bs, 2.5)), 1), round(float(np.percentile(bs, 97.5)), 1)],
                     "complete": all(v is not None for v in parts.values()),
                     "agent": mean("agent"), "agent_runs": runs, "he": mean("he"), "grid": mean("grid"),
                     "grid_done": len(m["grid"]), "_parts": parts})
    rows.sort(key=lambda r: (not r["complete"], -r["points"]))
    for i, r in enumerate(rows, 1):
        r["rank"] = i
        if i == 1:
            r["vs_leader"] = "leader"; continue
        common, diffs = paired_diffs(rows[0]["_parts"], r["_parts"], W, B, seed)
        if common is None:
            r["vs_leader"] = "not comparable"; continue
        lo, hi = np.percentile(diffs, [2.5, 97.5])
        r["vs_leader"] = "behind" if lo > 0 else ("ahead?" if hi < 0 else "tied")
        r["diff_ci"] = [round(float(lo), 1), round(float(hi), 1)]
    return rows


def table(rows, n_grid):
    W = PROTOCOL["weights"]
    out = [f"SOLEMN Points v1 (agent {W['agent']} / HumanEval+ {W['he']} / Grid-Hard {W['grid']}; 95% interval; paired vs leader)"]
    for r in rows:
        out.append(f"{r['rank']:2d} {r['name'][:32]:32s} {r['points']:5.1f} [{r['ci'][0]:5.1f}-{r['ci'][1]:5.1f}] "
                   f"{'complete' if r['complete'] else 'provisional':11s} agent {r['agent']} ({r['agent_runs']} runs) "
                   f"HE+ {r['he']} grid {r['grid']} ({r['grid_done']}/{n_grid})  {r['vs_leader']} {r.get('diff_ci', '')}")
    return "\n".join(out)
