# SOLEMN Points v1, agent sandbox: OpenCode 1.19.5 and the tools the 18 tasks use (Python 3.14, pytest, PyYAML, git).
# The run container keeps docker's default network so OpenCode can reach your model server; the check container that
# grades the result has no network.
FROM python:3.14-slim
RUN apt-get update && apt-get install -y --no-install-recommends bash ca-certificates curl git jq file tree bc less nano procps \
      unzip xz-utils patch diffutils gawk sed grep findutils iproute2 openssh-client nodejs npm && rm -rf /var/lib/apt/lists/*
RUN pip install --no-cache-dir pytest==9.2.0 pyyaml==6.0.5
RUN npm install -g opencode-ai@1.19.5 && npm cache clean --force && opencode --version
# OpenCode config folder template (its plugin package); the run copies it to ~/.config/opencode with the run's opencode.json
COPY opencode/package.json opencode/package-lock.json /opt/opencode-base/
RUN cd /opt/opencode-base && npm ci --no-audit --no-fund && npm cache clean --force && chmod -R a+rX /opt/opencode-base
RUN useradd -m -u 1000 agent && mkdir -p /work && chown agent /work
USER agent
WORKDIR /work
