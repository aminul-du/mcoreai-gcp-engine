# syntax=docker/dockerfile:1.7
FROM node:22-trixie-slim AS node-runtime
FROM debian:13.8-slim AS runtime

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080 \
    HOST=0.0.0.0 \
    TMPDIR=/tmp

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        bash ca-certificates git openssh-client openssh-server python3 \
    && rm -f /etc/ssh/ssh_host_* \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --gid 10001 mcoreai \
    && useradd --uid 10001 --gid 10001 --no-create-home --home-dir /workspace --shell /bin/bash --password '*' mcoreai

RUN install -d -o 10001 -g 10001 /workspace

WORKDIR /app

COPY --chown=10001:10001 app.py /app/app.py
COPY --chown=10001:10001 sovereign-config.json /app/sovereign-config.json

COPY --chown=10001:10001 mcore.bashrc /app/mcore.bashrc

COPY sshd_config start-sshd.sh /app/

RUN bash -n /app/mcore.bashrc \
    && bash -n /app/start-sshd.sh \
    && printf '%s\n' '. /app/mcore.bashrc' >> /etc/bash.bashrc

USER 10001:10001

EXPOSE 8080

ENTRYPOINT ["python3", "/app/app.py"]


FROM runtime AS github-tools
USER 0:0
COPY --from=node-runtime /usr/local/bin/node /usr/local/bin/node
COPY --from=node-runtime /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/npm
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && apt-get update \
    && apt-get install -y --no-install-recommends gh libatomic1 \
    && rm -rf /var/lib/apt/lists/* \
    && npm_config_ignore_scripts=false npm install -g @github/copilot \
    && npm cache clean --force \
    && gh --version \
    && copilot --version
USER 10001:10001

FROM runtime AS engine
