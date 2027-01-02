# SOLEMN receipts (SOLEMN v1)



## 7G  (`Qwen4-35B-A3B-Cyber-REAP128s-pub-7Ga-mixFFFFFEEE.gguf`)

| Stage | What it did | Agent | HumanEval+ | Grid-Hard | Gate |
|---|---|---|---|---|---|
| m1pub7-base | prune (REAP, 128/256 experts, public calibration) + KL-guided expert mix FFFFFEEE (IQ2_XXS/IQ2_S) + Q4_K output head and attention | 91.7% | 78.7% | 30.6% | kept |

**Release candidate 7G: m1pub7-base**


## 8G  (`Qwen4-35B-A3B-Cyber-REAP128s-pub-8gM1-mixFFFEEAAA.gguf`)

| Stage | What it did | Agent | HumanEval+ | Grid-Hard | Gate |
|---|---|---|---|---|---|
| m1pub-base | prune (REAP, 128/256 experts, public calibration) + quantize (IQ2_XXS/IQ2_S/IQ3_XXS mix) | 92.6% | 84.8% | 33.3% | kept |
| m1pub-sft1 | heal: LoRA on 259 single-answer 397B traces | 91.7% | 84.1% | 20.8% | rejected |
| m1pub-sft2qa | heal: same data, trained on the deployed 2-3 bit experts (quantization-aware) | 94.4% | 85.4% | 16.7% | rejected |
| m1pub-sft3 | heal QA + 139 multi-step 397B agent sessions (8k tokens) | 93.5% | 82.9% | 19.4% | rejected |
| m1pub-sft4 | heal QA + agent sessions at 12k tokens + hard-task answers (Glimmer/16 GB/397B) | 91.7% | 85.4% | 12.5% | rejected |
| m1pub-sft5 | reinforce: LoRA on its OWN verified successes (2 samples per non-test grid task + practice-pool agent sessions), QA, 12k | 89.8% | 81.7% | 33.3% | rejected |
| m1pub-dpo1 | DPO (+RPO) on the base model's own pass/fail pairs (63: shortest pass vs failed attempt); starts from the base (sft5 was rejected) | 93.5% | 86.0% | 38.9% | kept |
| m1pub-soup | LoRA soup: sft2qa + sft3 + sft4 at 1/3 each (average of their weight updates) | 89.8% | 79.3% | 12.5% | rejected |
| m1pub-sft6 | reinforce: own verified successes incl. debug-loop fixes and weak-spot tasks, QA, 12k | 89.8% | 86.0% | 27.8% | rejected |
| m1pub-sft7 | reinforce: sft6 data + the 19 hardest train tasks re-solved with an 8192 thinking budget, QA, 12k | 92.6% | 83.5% | 36.1% | rejected |
| m1pub-dpo2 | iterative DPO round 1: pairs from the best model's own attempts (4 x 110 practice tasks at 8192), DPO from that model | 94.4% | 89.6% | 33.3% | rejected |

**Release candidate 8G: m1pub-dpo1**


## 10G  (`Qwen4-35B-A3B-Cyber-REAP128s-pub-3080A-expIQ3XXS.gguf`)

| Stage | What it did | Agent | HumanEval+ | Grid-Hard | Gate |
|---|---|---|---|---|---|
| pub3080a-base | prune (REAP 128/256) + quantize (experts IQ3_XXS) | 97.2% | 83.5% | 34.7% | kept |
| pub3080a-sft1 | heal: sft1 LoRA | 92.6% | 85.4% | 16.7% | rejected |

**Release candidate 10G: pub3080a-base**


## 16G  (`Qwen4-35B-A3B-Cyber-REAP128s-pub-Q4_K_M.gguf`)

| Stage | What it did | Agent | HumanEval+ | Grid-Hard | Gate |
|---|---|---|---|---|---|
| reap16-base | prune (REAP 128/256) + quantize (Q4_K_M) | 95.4% | 84.8% | 38.9% | kept |
| reap128spub-sft1 | heal: sft1 LoRA | 92.6% | 89.6% | 20.8% | rejected |

**Release candidate 16G: reap16-base**
