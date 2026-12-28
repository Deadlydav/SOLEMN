# SOLEMN Points v1, HumanEval+ evaluator: EvalPlus 0.3.1, run with --network none on the model's answers
FROM python:3.14-slim
RUN pip install --no-cache-dir evalplus==0.3.1
