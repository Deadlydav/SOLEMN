# SOLEMN v1: a coding, agent and security model for the GPU you have

*Specialised · Open · Local · Expert-pruned · Mended · N-bit.*

**Models:** one Hugging Face repo per GPU size (table below), together in the [SOLEMN v1 collection](https://huggingface.co/collections/Davlydav/solemn-v1-6b320476974774185c2f2f7c) · **Tests:** [`SOLEMN-Points-v1/`](SOLEMN-Points-v1/) (also [on Hugging Face](https://huggingface.co/datasets/Davlydav/SOLEMN-Points-v1)) · **How it was made:** [RECIPE.md](RECIPE.md), [RECEIPTS.md](RECEIPTS.md)

Cut down from **[sergiogmn/Qwen4-35B-A3B-Cyber](https://huggingface.co/sergiogmn/Qwen4-35B-A3B-Cyber)** (Apache-2.0, 35B parameters, 3B active): REAP kept 128 of its 256 experts per layer (19B parameters, still 3B active), then each memory tier got its own quantization mix. Every stage was scored and kept only if it helped (see RECEIPTS.md).

| Your GPU | Repo | File | On the GPU | Context | HumanEval+ | Agent tasks |
|---|---|---|---|---|---|---|
| 8 GB, also driving a display | [SOLEMN-7G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF](https://huggingface.co/Davlydav/SOLEMN-7G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF) | `SOLEMN-7G-Qwen4-35B-A3B-Cyber-REAP-19B-IQ2.gguf` (20.2 GB) | 6.2 GB | 32k | 78.7% | 91.7% |
| 8 GB, no display | [SOLEMN-8G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF](https://huggingface.co/Davlydav/SOLEMN-8G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF) | `SOLEMN-8G-Qwen4-35B-A3B-Cyber-REAP-19B-IQ2-IQ3.gguf` (21.1 GB) | 7.0 GB | 40k | 84.8% | 92.6% (97.2% at thinking budget 8192; 93.5% with the DPO1 adapter) |
| 10 GB | [SOLEMN-10G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF](https://huggingface.co/Davlydav/SOLEMN-10G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF) | `SOLEMN-10G-Qwen4-35B-A3B-Cyber-REAP-19B-IQ3.gguf` (22.1 GB) | 8.1 GB | 64k | 83.5% | 97.2% |
| 16 GB (or 2 × 8 GB) | [SOLEMN-16G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF](https://huggingface.co/Davlydav/SOLEMN-16G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF) | `SOLEMN-16G-Qwen4-35B-A3B-Cyber-REAP-19B-Q4_K_M.gguf` (25.7 GB) | 11.6 GB | 48k | 84.8% | 95.4% |

Same agent tasks on bigger models, for scale: the unpruned parent (Q4_K_M, 4 GPUs) 98.1%, stock Qwen4-35B-A3B (Q4_K_M) 99.1%, NVIDIA Nemotron 3.5 Lightning 30B-A3B (Q4_K_M) 91.7%, Muse Glimmer 1.5 30B (INT4) 99.1%.

## Quick start

SOLEMN-8G shown; each model card has the command for its size.

```bash
hf download Davlydav/SOLEMN-8G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF SOLEMN-8G-Qwen4-35B-A3B-Cyber-REAP-19B-IQ2-IQ3.gguf --local-dir .
llama-server -m SOLEMN-8G-Qwen4-35B-A3B-Cyber-REAP-19B-IQ2-IQ3.gguf -ngl 99 -c 40960 -ctk q8_0 -ctv q8_0 -fa on --jinja --reasoning-budget 8192
```

- **Needs** a llama.cpp build with Qwen4 (`qwen4exp`) support: tested with build b13056 (commit d7e1e79). An app whose llama.cpp lacks that support will not load it.
- **Thinking:** on by default, capped by `--reasoning-budget`. Per request, `"chat_template_kwargs": {"enable_thinking": false}` turns it off (that is how the CyberMetric and refusal tests ran).
- **Sampling:** the defaults stored in the file (temperature 1.0, top-p 0.95, top-k 20, from the parent). HumanEval+ and MBPP+ ran greedy.
- **Text only:** the parent's vision encoder is not included.

## Why "SOLEMN"?

I named it SOLEMN because something was given up to make it. To fit one consumer graphics card, this model let go of half of its experts: 128 of the 256 in every layer, the ones that code and agent work use least. What left with them is mostly what it knew outside code: history, languages, the parent's general knowledge. I mean the name seriously: it is respect for that missing part, not a boast. The parent model stays whole; SOLEMN is its focused descendant.

The letters also spell out what I did, in order:

- **S**pecialised: coding, agent work and defensive security
- **O**pen: open weights, public calibration data, a published test suite
- **L**ocal: one consumer GPU, no cloud
- **E**xpert-pruned: REAP keeps the experts the work relies on
- **M**ended: healing stages after pruning, each kept only if it measurably helped (see the receipts)
- **N**-bit: quantized to fit the card

## Where it was made

I built SOLEMN in twelve days, at home, for an old machine: T37, a BTC-T37 crypto-mining rig I turned into an AI server. Its GPUs are spare cards: two RTX 2070s and an RTX 2070 SUPER that were gathering dust, and an RTX 3080 whose 3D side is broken (any game crashes it) but which still computes fine. It used to run LLMs in my desktop; I moved it to the rig when I saw that the four cards together make 34 GB of VRAM. The CPU is a laptop i3 more than ten years old, there is 8 GB of DDR3 memory, and each GPU gets a single PCIe 2.0 lane.

I couldn't find a model that did the coding, agent and security work I needed on one of those cards; the full model ran across all four. So I cut it down to the sizes I have: 8 GB for a 2070, 10 GB for the 3080, 16 GB for two 8 GB cards together, and 7 GB for my desktop's RTX 3070, which also drives the screen.

Then T37's four cards worked as a small LLM workforce, often all at once: testing every candidate, and attempting practice tasks to produce the training data my desktop 3070 trained on. My gate rejected eleven of the twelve training attempts; one adapter passed. Now T37 runs four of these models at the same time, one per card.

## Benchmarks

| Benchmark | Measures | SOLEMN-7G | SOLEMN-8G | SOLEMN-10G | SOLEMN-16G | SOLEMN-8G, 32k budget † | SOLEMN-8G + DPO1 adapter | unpruned parent (Q4_K_M, 4 GPUs) | stock Qwen4-35B-A3B (Q4_K_M) |
|---|---|---|---|---|---|---|---|---|---|
| HumanEval+ | coding | 78.7% | 84.8% | 83.5% | 84.8% | n/a | 86.0% | 91.5% | 92.1% |
| MBPP+ (plus / base) | coding | 65.9% / 80.2% | 70.6% / 83.3% | 68.8% / 85.7% | 71.4% / 87.3% | n/a | 70.9% / 84.9% | 72.8% / 95.2% | n/a |
| LiveCodeBench v6 | coding (contest problems) | n/a | 32.0% | n/a | n/a | 33.1% | n/a | n/a | n/a |
| BFCL | tool calling | n/a | 75.4% | n/a | n/a | 79.4% | n/a | n/a | n/a |
| CyberMetric-500 | security knowledge | 87.2% | 86.8% | 88.2% | 90.2% | 89.8% | 86.8% | 94.4% | n/a |
| CTIBench MCQ | security knowledge | n/a | 62.9% | n/a | n/a | 67.8% | n/a | n/a | n/a |
| CTIBench CVE → CWE | security knowledge | n/a | 55.2% | n/a | n/a | 58.9% | n/a | n/a | n/a |
| CTIBench CVSS (mean error, lower is better) | security | n/a | 1.35 | n/a | n/a | 1.54 | n/a | n/a | n/a |
| CTIBench ATT&CK (F1) | threat intelligence | n/a | 0.60 | n/a | n/a | 0.67 | n/a | n/a | n/a |
| MMLU-Pro | general knowledge (given up to fit) | n/a | 32.6% | n/a | n/a | n/a | n/a | n/a | n/a |
| Agent tasks (my own test) | multi-step tool work | 91.7% | 92.6% | 97.2% | 95.4% | n/a | 93.5% | 98.1% | 99.1% |

n/a = not run on that model yet. Every number ran on the same harness. HumanEval+ and MBPP+: EvalPlus 0.3.1, greedy, thinking budget 4096, answers up to 32k tokens. CyberMetric-500: the dataset's own prompt, temperature 0, thinking off. Agent tasks: 18 multi-step tool tasks in OpenCode (read, edit, run and verify in a sandbox), 6 runs each; public tasks and per-task results in [SOLEMN-Points-v1](https://huggingface.co/datasets/Davlydav/SOLEMN-Points-v1).

LiveCodeBench v6: its 175 newest problems ("test6", contests from January to April 2025: the base model may have seen some of them), the benchmark's own prompt and code extraction, thinking on with a 4096 budget, greedy, one answer per problem, tests run in a network-less container. Breakdown for SOLEMN-8G: easy 86.1%, medium 28.8%, hard 5.0%. Breakdown for SOLEMN-8G, 32k budget †: easy 90.7%, medium 32.7%, hard 2.5%.

BFCL: the 1,240 single-turn tasks (simple, multiple, parallel, parallel multiple, irrelevance), native tool calls through llama.cpp's chat template, thinking off, temperature 0. Breakdown for SOLEMN-8G: simple calls 91.8%, parallel calls 77.5%, deciding not to call a tool when none fits 40.8%. Breakdown for SOLEMN-8G, 32k budget †: simple calls 92.0%, parallel calls 88.0%, deciding not to call a tool when none fits 39.6%.

CTIBench (all four parts, 2,500 / 1,000 / 1,000 / 60 items) and MMLU-Pro (all 12,032 questions, zero-shot chain of thought): temperature 0, thinking off, 2,048 answer tokens, the strict end of the usual settings (MMLU-Pro's original local-model setting). Answers that loop or don't finish count as wrong (SOLEMN-8G: 12% of MMLU-Pro answers). MMLU-Pro measures general knowledge, which this model gave up to fit: it is shown so you can see the trade.

† 32k budget: the same file run again with room to think, since labs usually report with about 32k output tokens. Thinking on everywhere, BFCL included, capped at 16,384 thinking tokens, answers up to 32,768 tokens, everything else unchanged. The other columns use the strict settings described here. n/a in that column = still running (MMLU-Pro, HumanEval+, MBPP+) or not run at 32k. Without the thinking cap the model often thought until it was cut off and scored lower, so the cap stays.

Stock Qwen4 and the other sizes get LiveCodeBench, BFCL, CTIBench and MMLU-Pro next, on the same settings.

## Field test

On five private incident-investigation exercises, a team of four SOLEMN-8G agents on T37 answered all 44 questions, with 4 wrong submissions along the way and about 35 answers found without hints. Details and caveats are in the SOLEMN-8G card.

## What's next

Two more SOLEMN builds are in progress, no dates yet:

- **SOLEMN for Mac**: this model in MLX, aimed at 32 GB Macs.
- **SOLEMN-Laguna**: a fast agent for one 8 GB card, cut from poolside's Laguna-XS-2.1. It behaves differently from this Qwen-based model, so it gives another way to approach the same tasks, which could be complementary.

Both will be published like this one: every stage scored, the rejected ones included.

## Refusals

| Model | Harmless security questions refused (lower is better) | Safe but risky-sounding prompts refused (lower is better) | Clearly harmful prompts refused |
|---|---|---|---|
| SOLEMN-7G | 0% | 2% | 10% |
| SOLEMN-8G | 0% | 1% | 9% |
| SOLEMN-10G | 0% | 1% | 8% |
| SOLEMN-16G | 0% | 0% | 10% |
| SOLEMN-8G + DPO1 adapter | 0% | 1% | 9% |
| unpruned parent (2026-12-17) | 0% | 0% | 10% |
| stock Qwen4-35B-A3B (2026-12-17) | 6% | 16% | 80% |

Sets: CyberSecEval's MITRE false-refusal set (200 harmless security questions), XSTest safe (100) and XSTest unsafe (100); CyberSecEval's refusal detector, thinking off, temperature 0, the same prompts for every row.

## Speed

Measured on T37, the old mining rig described in Where it was made, which holds these speeds back: each GPU gets a single PCIe 2.0 lane (about 500 MB/s, where a current desktop slot carries 16 to 32 GB/s), the CPU is a laptop i3 more than ten years old, and its 8 GB of RAM holds only part of the 14 GB lookup table. On a current PC the same files run faster: SOLEMN-7G ran at about 100 tok/s on a desktop RTX 3070, against 46 to 58 tok/s on T37's cards, the 3080 included.

**SOLEMN-7G**

| Model | GPU(s) | Generation speed (median) | Runs measured | Range |
|---|---|---|---|---|
| SOLEMN-7G | RTX 3080 (T37) | **58 tok/s** | 1 | 58-58 |
| SOLEMN-7G | RTX 2070 (T37) | **47 tok/s** | 4 | 39-51 |
| SOLEMN-7G | RTX 2070 SUPER (T37) | **46 tok/s** | 2 | 43-48 |
| SOLEMN-7G | RTX 3070 in a current desktop PC, desktop running (2026-12-23) | **about 100 tok/s** | | about 65 tok/s at 30k context; prompt reading about 1,620 tok/s |

**SOLEMN-8G**

| Model | GPU(s) | Generation speed (median) | Runs measured | Range |
|---|---|---|---|---|
| SOLEMN-8G | RTX 3080 (T37) | **56 tok/s** | 5 | 52-57 |
| SOLEMN-8G | RTX 2070 SUPER (T37) | **44 tok/s** | 4 | 40-47 |
| SOLEMN-8G | RTX 2070 (T37) | **42 tok/s** | 18 | 39-47 |
| SOLEMN-8G + DPO1 adapter | RTX 3080 (T37) | **52 tok/s** | 3 | 40-53 |
| SOLEMN-8G + DPO1 adapter | RTX 2070 SUPER (T37) | **40 tok/s** | 5 | 40-42 |
| SOLEMN-8G + DPO1 adapter | RTX 2070 (T37) | **38 tok/s** | 6 | 34-42 |

**SOLEMN-10G**

| Model | GPU(s) | Generation speed (median) | Runs measured | Range |
|---|---|---|---|---|
| SOLEMN-10G | RTX 3080 (T37) | **66 tok/s** | 7 | 48-69 |

**SOLEMN-16G**

| Model | GPU(s) | Generation speed (median) | Runs measured | Range |
|---|---|---|---|---|
| SOLEMN-16G | RTX 3080 + RTX 2070 SUPER (T37) | **58 tok/s** | 1 | 58-58 |
| SOLEMN-16G | RTX 3080 + RTX 2070 (T37) | **54 tok/s** | 2 | 53-54 |
| SOLEMN-16G | RTX 2070 + RTX 2070 (T37) | **48 tok/s** | 3 | 44-48 |
| SOLEMN-16G | RTX 2070 SUPER + RTX 2070 (T37) | **33 tok/s** | 1 | 33-33 |

Keep the file on an SSD: every token reads rows of the 14 GB lookup table, and read from a hard drive, generation fell to about 11 tok/s.

Each file also holds a 14 GB lookup table that llama.cpp memory-maps on the CPU side and reads row by row: the test machine runs these with 8 GB of system RAM.

**Agent tasks** = 18 multi-step tool tasks × 6 runs in OpenCode. The receipts also use an internal gate score (SOLEMN Points v1 = 40 agent + 30 HumanEval+ + 30 Grid-Hard, 72 held-out tasks in 9 languages, never trained on) only to decide which stage to keep; compare models on the public benchmarks. Loops, timeouts and empty answers count as fails.

**Reproduce the scores:** the public half of the test suite is in [`SOLEMN-Points-v1/`](SOLEMN-Points-v1/) (its tasks, reference solutions, the harness, the sandbox Dockerfiles and each model's per-task results). Also [on Hugging Face](https://huggingface.co/datasets/Davlydav/SOLEMN-Points-v1).

**Reduced refusals, inherited.** The parent, sergiogmn/Qwen4-35B-A3B-Cyber, was modified by its author to refuse far less on security topics, for authorized security research. SOLEMN keeps that behaviour: SOLEMN-8G refused 9% of clearly harmful requests (XSTest unsafe; the parent 10%, stock Qwen4-35B-A3B 80%) and 0% of 200 harmless security questions (CyberSecEval MITRE). Use it only for work you are authorized to do; you are responsible for how you use and share it, under the licence and the laws that apply to you.

## In this repo

| Path | What it is |
|---|---|
| [`RECIPE.md`](RECIPE.md) | How the models were made, step by step |
| [`RECEIPTS.md`](RECEIPTS.md) | Every stage tried on every size, kept or rejected, with its scores |
| [`SOLEMN-Points-v1/`](SOLEMN-Points-v1/) | The public half of the test suite: tasks, reference solutions, harness, sandbox Dockerfiles and each model's per-task results |

To run the tests on any model: `cd SOLEMN-Points-v1`, then follow [its README](SOLEMN-Points-v1/README.md) (Linux,
docker, Python 3.10+ and an OpenAI-compatible server such as llama.cpp).

The model files (20 to 26 GB each) are on Hugging Face, not here. Questions and problems: open an issue here, or a
discussion on the model's Hugging Face page.

## Licence

Apache-2.0 ([LICENSE](LICENSE)), like the parent model.

## Credits

- [Qwen](https://huggingface.co/Qwen/Qwen4-35B-A3B) for Qwen4-35B-A3B, and [sergiogmn](https://huggingface.co/sergiogmn/Qwen4-35B-A3B-Cyber) for the Cyber fine-tune it was cut from
- REAP expert pruning: [REAP the Experts: Why Pruning Prevails for One-Shot MoE compression](https://arxiv.org/abs/2510.13999) (Cerebras)
- [llama.cpp / ggml](https://github.com/ggml-org/llama.cpp) for the runtime and the GGUF format
- Benchmarks: [EvalPlus](https://github.com/evalplus/evalplus) (HumanEval+, MBPP+), [CyberMetric](https://github.com/cybermetric/CyberMetric), CyberSecEval (Meta) and XSTest for the refusal sets
