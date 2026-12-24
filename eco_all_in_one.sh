#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="/home/mcoreai/mcoreai-gcp-engine"
REPO_SLUG="aminul-du/mcoreai-gcp-engine"
WF_FILE=".github/workflows/portable-oci-release.yml"
IMAGE_REF="ghcr.io/aminul-du/mcoreai-gcp-engine"

cd "$REPO_DIR"

echo "=== [1/5] Patching workflow auth guard for GHCR vs GCP ==="
python3 - <<'PY'
from pathlib import Path

p = Path(".github/workflows/portable-oci-release.yml")
text = p.read_text(encoding="utf-8")

# Ensure id-token permission exists for WIF if needed without breaking existing permissions
if "id-token:" not in text and "permissions:" in text:
    text = text.replace(
        "permissions:\n  contents: read",
        "permissions:\n  contents: read\n  id-token: write\n  packages: write",
        1,
    )

# Gate google-github-actions/auth@v2 so GHCR runs don't fail on missing GCP WIF/JSON
old_step = "- uses: google-github-actions/auth@v2"
if old_step in text and "if: ${{ startsWith(inputs.image_ref, 'ghcr.io/') == false" not in text:
    guard = (
        "        if: ${{ inputs.image_ref != '' && !startsWith(inputs.image_ref, 'ghcr.io/') && "
        "(vars.GCP_WORKLOAD_IDENTITY_PROVIDER != '' || secrets.GCP_SA_KEY != '') }}\n"
        "        uses: google-github-actions/auth@v2"
    )
    text = text.replace("        uses: google-github-actions/auth@v2", guard, 1)

p.write_text(text, encoding="utf-8")
PY
git diff "$WF_FILE" || true

echo "=== [2/5] Commit & push workflow fix ==="
git add "$WF_FILE" eco_all_in_one.sh
if ! git diff --cached --quiet; then
  git commit -m "fix(ci): skip GCP auth for GHCR pushes and guard WIF/key inputs"
  git push origin main
else
  echo "No staged changes to commit."
fi

echo "=== [3/5] Re-trigger portable-oci-release.yml & wait ==="
gh workflow run portable-oci-release.yml \
  --repo "$REPO_SLUG" \
  --ref main \
  -f publish_image=true \
  -f image_ref="$IMAGE_REF" \
  -f vertex_enabled=false

sleep 5
RUN_ID="$(gh run list \
  --repo "$REPO_SLUG" \
  --workflow portable-oci-release.yml \
  --branch main \
  --limit 1 \
  --json databaseId \
  --jq '.[0].databaseId')"
echo "Watching run: $RUN_ID"
gh run watch "$RUN_ID" --repo "$REPO_SLUG" --exit-status || {
  echo "Run $RUN_ID failed; fetching failed logs:"
  gh run view "$RUN_ID" --repo "$REPO_SLUG" --log-failed || true
  exit 1
}

echo "=== [4/5] Confirm nvidia-container-toolkit & Docker Compose ==="
dpkg -l | grep -E 'nvidia-container-toolkit|docker-compose' || true
docker compose version
if command -v apt-get >/dev/null 2>&1; then
  sudo -n apt-get update -qq || true
  apt-cache policy nvidia-container-toolkit || true
  if [ -x /usr/bin/nvidia-ctk ]; then
    nvidia-ctk --version
  fi
fi

echo "=== [5/5] Verify local container & GPU passthrough ==="
docker exec mcoreai-gcp-engine-local python3 --version || true
curl -sf http://127.0.0.1:18080/health && echo "" || true
if command -v nvidia-smi >/dev/null 2>&1; then
  nvidia-smi -L || true
  docker run --rm --gpus all nvidia/cuda:12.6.3-base-ubuntu24.04 nvidia-smi -L || true
else
  echo "nvidia-smi not in WSL2 PATH; check Windows host driver / Docker Desktop WSL2 GPU integration."
fi
echo "=== DONE ==="
