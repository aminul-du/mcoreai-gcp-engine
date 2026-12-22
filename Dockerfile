# syntax=docker/dockerfile:1.7
# Reconciled runtime: Python 3.12 (amd64 + arm64 multi-platform index)
# Digest status: PINNED (python:3.12-slim@sha256:d348349087e79cfc52b4a3eda389c62ff9cee8f71f01cafb9e0f4e3e7eb70c14)
FROM python:3.12-slim@sha256:d348349087e79cfc52b4a3eda389c62ff9cee8f71f01cafb9e0f4e3e7eb70c14

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080 \
    HOST=0.0.0.0 \
    TMPDIR=/tmp

RUN apt-get update \
    && apt-get install -y --no-install-recommends bash ca-certificates git openssh-client \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --gid 10001 mcoreai \
    && useradd --uid 10001 --gid 10001 --no-create-home --home-dir /nonexistent --shell /usr/sbin/nologin mcoreai

RUN install -d -o 10001 -g 10001 /workspace

WORKDIR /app

COPY --chown=10001:10001 app.py /app/app.py
COPY --chown=10001:10001 sovereign-config.json /app/sovereign-config.json

COPY --chown=10001:10001 mcore.bashrc /app/mcore.bashrc

RUN bash -n /app/mcore.bashrc

USER 10001:10001

EXPOSE 8080

ENTRYPOINT ["python3", "/app/app.py"]
