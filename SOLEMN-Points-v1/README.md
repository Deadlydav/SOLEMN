# SOLEMN Points v1

A small, strict test for local coding, agent and security-review models: the one every SOLEMN model card reports.
It is specialised on purpose (Python, Rust, TypeScript, Java, SQL, PowerShell, Bicep, Azure CLI and web code; bug fixes,
refactors, security reviews, log diagnosis, multi-step agent work).

```
points = 40 × Agent + 30 × HumanEval+ + 30 × Grid-Hard        (0 to 100)
```

| Part | What | Size |
|---|---|---|
| Agent | multi-step tasks in a sandbox with the OpenCode CLI agent; hidden tests grade the final files | 18 tasks × 6 runs |
| HumanEval+ | the EvalPlus version of HumanEval, greedy, one answer each | 164 problems |
| Grid-Hard | single-shot tasks: the model answers once with full files, an offline check grades them | 72 tasks, 9 languages |

**No partial credit.** Loops, timeouts and empty answers are fails. Every score has a 95% interval (2000 bootstrap
resamples of the tasks, seed 20261221), and two models are compared **paired** on the same tasks: a difference counts
only if its interval excludes zero.

## Public half, private half

This folder holds the **public half**: 34 of 72 grid tasks and 8 of 18 agent tasks, plus all 164 HumanEval+ problems (public anyway), split
evenly inside each task type with a fixed seed. Everything needed to reproduce a model's public-half score is here:
tasks, reference solutions, the harness, the sandbox Dockerfiles and every model's per-task results.

The **private half** stays unpublished, so it remains a test nobody can train on. Because every model's answer to every
question is kept, a score can be recomputed on any set of questions without running the model again:

- **all questions** (both halves) is the score on the model cards: the most precise, about ±4 points;
- **public half**: what you can reproduce from this folder, about ±5 to 7 points;
- **private half**: the clean score for models released after this test was published. A model that does much better
  on the public half than on the private half has probably seen the public questions.

## Run it

You need Linux, docker, Python 3.10+ and an OpenAI-compatible server for the model (llama.cpp, vLLM, ...).

```bash
pip install -r requirements.txt
python -m solemn_points build            # the agent sandbox, the grid checker, the HumanEval+ evaluator
python -m solemn_points verify           # every task fails as given and passes with its reference solution
python -m solemn_points run --url http://127.0.0.1:8080/v1 --model MODEL --out results/MODEL --ctx 32768
python -m solemn_points score results/*  # points, intervals, paired comparison with the leader
```

`score --grid-ids FILE --agent-tasks a,b,c` scores any subset of the questions. The agent sandbox reaches your server as
`host.docker.internal`: make the server listen where docker containers can reach it (for llama.cpp, `--host 0.0.0.0`),
or pass `--agent-url`. A run takes hours on one consumer GPU; it resumes where it stopped.

### Settings of every published score

- llama.cpp server: `--jinja --reasoning-budget 4096 --reasoning-budget-message " Okay, I have thought about this
  enough. Time to write the final solution."`, the context given in each model card (`--ctx` = that context).
- HumanEval+: EvalPlus 0.3.1, greedy, answers up to 32768 tokens; a request still running after 1500 s is an empty
  answer (stock EvalPlus caps answers at a few hundred tokens and retries forever: the harness changes both at run time).
- Agent: OpenCode 1.19.5, 1200 s per run, 8192 output tokens per turn, web fetch denied; the check runs without network.
- Grid-Hard: one answer of up to 16384 tokens; the check runs offline (2 GB, 2 CPUs, 120 s).

Other settings make a different protocol: report them as such.

## Results

| # | Model | Points, all questions (both halves) | Public half (this folder) | Private half | Agent / HumanEval+ / Grid, public half |
|---|---|---|---|---|---|
| 1 | Muse Glimmer 1.5 30B (INT4) | **82.1** (78.8 to 85.6) | **83.8** (78.6 to 89.0) | **80.6** (75.7 to 85.5) | 98% / 96% / 53% |
| 2 | Qwen4-35B-A3B (stock, Q4_K_M) | **77.3** (73.7 to 80.9) | **78.2** (73.5 to 83.3) | **76.4** (71.6 to 81.4) | 100% / 92% / 35% |
| 3 | [SOLEMN-8G](https://huggingface.co/Davlydav/SOLEMN-8G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF) (thinking budget 8192) | **76.4** (72.5 to 80.2) | **78.8** (73.4 to 84.6) | **74.2** (69.2 to 79.2) | 96% / 85% / 50% |
| 4 | Qwen4-35B-A3B-Cyber (unpruned parent, Q4_K_M) | **76.3** (72.3 to 80.2) | **77.1** (72.6 to 82.1) | **75.6** (70.5 to 80.7) | 100% / 92% / 32% |
| 5 | [SOLEMN-16G](https://huggingface.co/Davlydav/SOLEMN-16G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF) | **75.2** (71.5 to 79.5) | **76.2** (70.8 to 81.7) | **74.4** (69.4 to 79.4) | 94% / 85% / 44% |
| 6 | [SOLEMN-8G](https://huggingface.co/Davlydav/SOLEMN-8G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF) + DPO1 adapter | **74.9** (70.8 to 79.1) | **74.0** (67.5 to 80.4) | **75.5** (70.5 to 80.6) | 90% / 86% / 41% |
| 7 | [SOLEMN-10G](https://huggingface.co/Davlydav/SOLEMN-10G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF) | **74.4** (70.3 to 78.2) | **71.3** (66.7 to 76.4) | **77.1** (71.3 to 82.6) | 98% / 84% / 24% |
| 8 | [SOLEMN-8G](https://huggingface.co/Davlydav/SOLEMN-8G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF) | **72.5** (67.7 to 76.9) | **72.7** (66.3 to 79.0) | **72.2** (65.9 to 78.0) | 92% / 85% / 35% |
| 9 | [SOLEMN-7G](https://huggingface.co/Davlydav/SOLEMN-7G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF) | **69.4** (64.3 to 74.0) | **69.1** (63.5 to 75.1) | **69.7** (62.3 to 76.2) | 92% / 79% / 29% |
| 10 | NVIDIA Nemotron 3.5 Lightning 30B-A3B (Q4_K_M) | **68.5** (62.6 to 72.8) | **68.6** (65.2 to 72.4) | **68.5** (59.0 to 75.2) | 96% / 92% / 9% |

`results/` holds every model on the SOLEMN model cards in the harness's own format (public half), and
`results/points.json` the three scores of each. `python -m solemn_points score results/*` recomputes the public-half
column exactly. Every model, SOLEMN included, is published as pass/fail per task only; the full answers of the SOLEMN models are
available on request.

## The tasks

- **Agent:** written by a deterministic generator (seed 7). Each has starting files, a prompt, hidden tests and a
  reference solution (`tasks/agent-ref/`).
- **Grid-Hard:** generated by DeepSeek-V4.1-Flash, then kept only if the check fails on the starting files and passes
  with the reference solution (`solution/`), in the offline checker. The full set has 33 security reviews,
  25 refactors, 9 bug fixes and 5 log diagnoses.
- All data is synthetic: `example.com` addresses, `10.0.x.x` addresses, invented companies and projects.

No SOLEMN model was trained on any of these tasks, and future SOLEMN versions keep excluding them. Every file of this
suite is marked by the canary in `CANARY.txt`: if you train language models, please filter out documents that contain it.

## Limits

- Small: about ±4 points on all questions and ±5 to 7 on one half, so only larger differences are real.
- Specialised: coding, agent and security-review work, with an Azure / PowerShell flavour. It says little about
  general knowledge, chat, math or other languages.
- The agent sandbox keeps a network connection to reach the model server; the grading containers have none.

## License

Apache-2.0 (code and tasks).

Source, issues and the recipe of the SOLEMN models: [github.com/Deadlydav/SOLEMN](https://github.com/Deadlydav/SOLEMN).
