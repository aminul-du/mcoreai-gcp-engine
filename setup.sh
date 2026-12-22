#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
mode=${1:---up}
case "$mode" in
    --up|--check) ;;
    *) printf 'Usage: bash setup.sh [--check|--up]\n' >&2; exit 2 ;;
esac

for file in compose.yaml Dockerfile ais/workspace.json ais/OPERATIONS.md; do
    if [[ ! -s "$file" ]]; then
        printf 'Missing required file: %s\n' "$file" >&2
        exit 1
    fi
done

if ! command -v docker >/dev/null || ! docker compose version >/dev/null 2>&1; then
    if [[ "$mode" == --check ]]; then
        printf 'Docker with Compose v2 is required.\n' >&2
        exit 1
    fi
    . /etc/os-release
    if [[ "$ID" != debian || "$VERSION_ID" != 13 ]]; then
        printf 'Automatic prerequisite installation requires Debian 13.\n' >&2
        exit 1
    fi
    admin=()
    if [[ $EUID -ne 0 ]]; then
        admin=(sudo)
    fi
    "${admin[@]}" apt-get update
    "${admin[@]}" apt-get install -y docker.io docker-compose
fi

if ! docker info >/dev/null 2>&1; then
    printf 'Docker daemon is unavailable to this account. Use your authorized Docker context or administrator session.\n' >&2
    exit 1
fi

docker compose config --quiet
if [[ "$mode" == --check ]]; then
    printf 'PASS: bootstrap prerequisites and Compose configuration\n'
    exit 0
fi

if [[ -n "${MCORE_IMAGE:-}" ]]; then
    if [[ ! "$MCORE_IMAGE" =~ @sha256:[0-9a-f]{64}$ ]]; then
        printf 'MCORE_IMAGE must reference an approved immutable image digest.\n' >&2
        exit 1
    fi
    docker compose pull engine
    docker compose up -d --no-build --wait engine
else
    docker compose up -d --build --wait engine
fi
docker compose exec -T engine python3 -c 'from urllib.request import urlopen; import json; assert json.load(urlopen("http://127.0.0.1:8080/health", timeout=5))["status"] == "ok"; print("PASS: engine /health")'
