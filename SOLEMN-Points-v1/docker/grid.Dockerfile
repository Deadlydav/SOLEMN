# SOLEMN Points v1, grid checker: an offline runtime for the 9 task languages (Python, Rust, PowerShell, Azure CLI
# (mocked, no cloud), SQL (sqlite), Bicep, TypeScript, HTML/CSS/JS (jsdom), Java). Pinned to the versions every
# published score used; Ubuntu's own packages (rustc 1.75, OpenJDK 21, Node 18, sqlite 3.45, jq 1.7) follow 24.04.
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl wget git python3 python3-pip python3-venv \
      sqlite3 rustc cargo openjdk-21-jdk-headless nodejs npm jq libicu74 && rm -rf /var/lib/apt/lists/*
RUN pip3 install --break-system-packages -q pytest==9.2.0 pyyaml==6.0.5 requests==2.34.2
RUN npm install -g -s typescript@5.9.3 tsx@4.23.16 jsdom@24.1.3 css-tree@2.3.1 && npm cache clean --force
ENV NODE_PATH=/usr/local/lib/node_modules
RUN curl -sL https://github.com/PowerShell/PowerShell/releases/download/v7.4.6/powershell-7.4.6-linux-x64.tar.gz -o /tmp/ps.tgz \
 && mkdir -p /opt/pwsh && tar xzf /tmp/ps.tgz -C /opt/pwsh && chmod +x /opt/pwsh/pwsh && ln -s /opt/pwsh/pwsh /usr/local/bin/pwsh && rm /tmp/ps.tgz \
 && pwsh -NoProfile -c "Set-PSRepository PSGallery -InstallationPolicy Trusted; Install-Module Pester -RequiredVersion 6.3.0 -Scope AllUsers -Force"
RUN curl -sL https://github.com/Azure/bicep/releases/download/v0.50.24/bicep-linux-x64 -o /usr/local/bin/bicep \
 && chmod +x /usr/local/bin/bicep && bicep --version
# az mock: records each call, answers from /work/.azmock/responses.json (no network, no cloud)
COPY az-mock.py /usr/local/bin/az
RUN chmod +x /usr/local/bin/az
RUN userdel -r ubuntu 2>/dev/null; useradd -m -u 1000 agent && mkdir -p /work && chown agent /work
USER agent
WORKDIR /work
