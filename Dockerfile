# syntax=docker/dockerfile:1.7
# Reconciled runtime: Python 3.14 (amd64 + arm64 multi-platform index)
# Digest status: PINNED (python:3.14-slim@sha256:6d1ef73b35eb9aa9e2e268517bc82e2e8ec7a74dbac397b46c70b020331084d0)
FROM python:3.14-slim@sha256:6d1ef73b35eb9aa9e2e268517bc82e2e8ec7a74dbac397b46c70b020331084d0

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080 \
    HOST=0.0.0.0 \
    TMPDIR=/tmp

RUN groupadd --gid 10001 mcoreai \
    && useradd --uid 10001 --gid 10001 --no-create-home --home-dir /nonexistent --shell /usr/sbin/nologin mcoreai

WORKDIR /app

COPY --chown=10001:10001 app.py /app/app.py
COPY --chown=10001:10001 sovereign-config.json /app/sovereign-config.json

USER 10001:10001

EXPOSE 8080

ENTRYPOINT ["python3", "/app/app.py"]
