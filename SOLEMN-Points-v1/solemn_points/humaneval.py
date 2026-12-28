"""HumanEval+ part: EvalPlus 0.3.1 code generation against your server (greedy, one answer per problem), then the
evaluation of those answers in an offline container (generated code never runs on your machine).

Stock EvalPlus caps an answer at a few hundred tokens and retries a slow request forever, which a thinking model cannot
pass. Every published SOLEMN score used the two changes below, applied here at run time (nothing installed is edited):
  - answers may be up to 32768 tokens long;
  - a request still running after 1500 s returns an EMPTY answer (a fail), instead of being retried.
"""
import json, os, signal, subprocess, time
from pathlib import Path
from types import SimpleNamespace as NS

from . import PROTOCOL


def _patch(max_tokens, timeout_s):
    import openai
    from evalplus.gen.util import openai_request as R

    def end_of_time(signum, frame):
        raise Exception("end of time")

    def make_auto_request(*args, **kwargs):
        kwargs["max_tokens"] = max_tokens
        ret = None
        while ret is None:
            try:
                signal.signal(signal.SIGALRM, end_of_time)
                signal.alarm(timeout_s)
                ret = R.make_request(*args, **kwargs)
                signal.alarm(0)
            except openai.RateLimitError:
                signal.alarm(0); time.sleep(5)
            except openai.APIConnectionError:
                signal.alarm(0); time.sleep(5)
            except openai.APIError as e:
                print(e); signal.alarm(0)
            except Exception as e:
                signal.alarm(0)
                if str(e) == "end of time":          # a runaway answer: empty, counted as a fail
                    print("Timeout -> empty answer (runaway)")
                    return NS(choices=[NS(message=NS(content=""), finish_reason="length")])
                print("Unknown error. Waiting...", e); time.sleep(1)
        return ret

    R.make_auto_request = make_auto_request          # the OpenAI provider calls it through the module


def samples_file(out, model):
    return Path(out) / "evalplus" / "humaneval" / f"{model.replace('/', '--')}_openai_temp_0.0.jsonl"


def generate(url, model, out):
    p = PROTOCOL["humaneval"]
    os.environ.setdefault("OPENAI_API_KEY", "local")
    _patch(p["max_tokens"], p["timeout_s"])
    from evalplus.codegen import run_codegen
    run_codegen(model=model, dataset="humaneval", root=str(Path(out) / "evalplus"), greedy=True, backend="openai", base_url=url)
    return samples_file(out, model)


def evaluate(samples, image="solemn-points-evalplus"):
    """pass@1 (base, plus) from the offline container; writes <samples>_eval_results.json next to the samples."""
    cache = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "evalplus"
    cache.mkdir(parents=True, exist_ok=True)
    root = samples.parent.parent
    ev = subprocess.run(["docker", "run", "--rm", "--network", "none", "--user", f"{os.getuid()}:{os.getgid()}",
                         "-e", "HOME=/tmp", "-e", "XDG_CACHE_HOME=/cache", "-v", f"{cache}:/cache/evalplus", "-v", f"{root}:/s",
                         image, "evalplus.evaluate", "--dataset", "humaneval", "--samples", f"/s/humaneval/{samples.name}"],
                        capture_output=True, text=True)
    (samples.parent / "evaluate.log").write_text(ev.stdout + "\n--- stderr\n" + ev.stderr[-4000:])
    vals = [float(l.split()[1]) for l in ev.stdout.splitlines() if l.strip().startswith("pass@1")]
    return (vals + [None, None])[:2]


def run(url, model, out, image="solemn-points-evalplus"):
    s = generate(url, model, out)
    if not s.exists():
        return None, None, 0
    empty = sum(len(json.loads(l)["solution"].strip()) < 20 for l in open(s))
    base, plus = evaluate(s, image)
    return base, plus, empty


def per_task(out):
    """{task_id: 1.0 / 0.0} from the evaluation results (plus tests)."""
    res = {}
    for f in sorted((Path(out) / "evalplus" / "humaneval").glob("*_eval_results.json")):
        for tid, r in json.load(open(f))["eval"].items():
            res[tid] = float(r[0]["plus_status"] == "pass")
    return res
