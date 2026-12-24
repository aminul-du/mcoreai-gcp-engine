#!/usr/bin/env bash
set -euo pipefail
cd /home/mcoreai/mcoreai-gcp-engine

OLD_DIGEST="sha256:d348349087e79cfc52b4a3eda389c62ff9cee8f71f01cafb9e0f4e3e7eb70c14"
NEW_DIGEST="sha256:6d1ef73b35eb9aa9e2e268517bc82e2e8ec7a74dbac397b46c70b020331084d0"

# 1. Replace old Python 3.12 digest with real Python 3.14 multi-arch digest
sed -i "s/${OLD_DIGEST}/${NEW_DIGEST}/g" Dockerfile

# 2. Rebuild local image with real Python 3.14 digest & restart container
docker build -t mcoreai-gcp-engine:local .
docker rm -f mcoreai-gcp-engine-local >/dev/null 2>&1 || true
docker run -d \
  --name mcoreai-gcp-engine-local \
  -p 127.0.0.1:18080:8080 \
  --read-only \
  mcoreai-gcp-engine:local

sleep 2

# 3. Confirm Python 3.14 & health endpoint
docker exec mcoreai-gcp-engine-local python3 --version
curl -sf http://127.0.0.1:18080/health && echo ""

# 4. Commit & push to origin/main
git add Dockerfile upgtdeall.sh
git commit -m "fix(oci): pin real Python 3.14-slim multi-arch digest (sha256:6d1ef73b)"
git push origin main

echo "=== ALL DONE: HEAD=$(git rev-parse --short HEAD) | python:3.14-slim@${NEW_DIGEST} ==="
