# SOLEMN v1: the recipe

**S**pecialised · **O**pen · **L**ocal · **E**xpert-pruned · **M**ended · **N**-bit

A SOLEMN model is an open model specialised for one kind of work and cut down to fit one common GPU memory size, with every change measured. Mine (v1) are for coding, agent work and defensive security, in 7, 8, 10 and 16 GB. The name stands for the receipts as much as for the steps: **I keep a stage only if it does not make the model measurably worse.**

## Stages (v1)

| # | Stage | v1 method |
|---|---|---|
| 1 | Calibrate | Run public code, agent traces and public chat data through the parent and record how much each expert is used |
| 2 | Prune (**E**) | REAP: keep the top 128 of the 256 experts in every layer, ranked by router-weighted activation |
| 3 | Quantize (**N**) | One mix per GPU size, with an importance matrix from public data (for example, 8 GB: experts in IQ2_XXS, IQ2_S or IQ3_XXS by layer band) |
| 4 | Edit | Targeted changes: knowledge edits (ROME/MEMIT as rank-1 LoRA), steering, MoE router bias, optional refusal ablation (`-abl`). Computed on the size's own quantized weights, each with its own test. Not used in v1 |
| 5 | Heal (**M**) | Training on the model's own verified answers: RFT on its shortest correct answer to tasks it passes only sometimes, or DPO on its passing and failing answers to the same task. Answers from open teacher models can be added. Quantization-aware, on the edited model with the edits frozen, so it repairs both the pruning damage and the edits' side effects. The held-out tests are never used |
| 6 | Score + gate | Edit and heal adapters merged into one. Every stage is scored on the gate tests against the stage kept before it, and every edit's own test runs again after healing |

The pruning, quantization mixes and healing ran on my own scripts around llama.cpp and PyTorch. The test suite that scored every stage is published: [the agent task suite](https://huggingface.co/datasets/Davlydav/SOLEMN-Points-v1).

## Why I edit before I heal

An edit fixes a behaviour; healing smooths everything around it. An edit is a sharp, targeted change, and it has collateral damage: in my first test, an edit also moved the Colosseum and changed the Eiffel Tower's build year. Healing is a broad smoothing pass, the same tool that repairs pruning damage. Later training can wash an edit out, so:

1. The edits stay frozen during healing; healing trains around them.
2. I drop healing examples that contradict an edit (for example, a teacher answer that still uses `df.append`).
3. Every edit's own test must still pass after healing.

## The gate

- I score every stage on a gate: agent work (18 tasks × 6 runs, weight 40%), HumanEval+ (30%) and Grid-Hard (72 held-out tasks, never trained on, 30%). It only decides which stage to keep; compare models with the public benchmarks.
- A stage is **kept** only if it is not significantly worse than the stage before it (paired 95% bootstrap) **and** scores higher. Otherwise I **reject** it and the earlier stage ships.
- I score the unpruned parent the same way, so each card shows what the whole recipe cost and gained.

## What my model cards show

- The recipe version and the stages applied, rejected ones included.
- The receipts: each stage's agent, HumanEval+ and Grid-Hard results, and the gate decision.
- Teachers and data sources, with their licences. No private data, no client data, and nothing from the held-out tests.
- The limits: what the model gave up, mainly general knowledge outside code.

## If you make your own

The name is open, and so is the method. I'm not policing either: new ideas interest me more than copies of this recipe. A few guidelines only make SOLEMN models easier to find and compare:

- **Name:** `SOLEMN-`, the GPU memory it is built for, the parent's full name, what was done and the size left, then the format. Mine: `SOLEMN-8G-Qwen4-35B-A3B-Cyber-REAP-19B-GGUF`. With the parent's full name in it, a search for the parent finds yours. If you removed refusals, `abl` in the name tells people.
- **Tag:** `solemn` on Hugging Face.
- **Receipts:** what each stage did and what it cost, rejected stages included, and what the model gave up.

## Versioning

Changing a stage's method, the tests, the gate's weights or its rule makes a new version of my recipe (v2). I don't compare scores across versions.
