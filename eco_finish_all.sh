#!/usr/bin/env bash
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
  echo "ERROR: Run this script as 'mcoreai', not root (run 'exit' first)."
  exit 1
fi

REPO_DIR="/home/mcoreai/mcoreai-gcp-engine"
REPO_SLUG="aminul-du/mcoreai-gcp-engine"
WF_FILE=".github/workflows/portable-oci-release.yml"
IMAGE_REF="ghcr.io/aminul-du/mcoreai-gcp-engine"
GIT_NAME="Md. Aminul Islam"
GIT_EMAIL="aminul@aminul-du.com"
EXPECTED_GCP_ACCOUNT="aminulcse7@gmail.com"

cd "$REPO_DIR"

echo "=== [1/6] Lock Git identity, verify GCP account & cache sudo ==="
git config user.name "$GIT_NAME"
git config user.email "$GIT_EMAIL"
echo "GIT_USER=$(git config user.name) <$(git config user.email)>"
if command -v gcloud >/dev/null 2>&1; then
  ACTUAL_GCP="$(gcloud config get-value account 2>/dev/null || true)"
  echo "GCP_ACCOUNT=${ACTUAL_GCP:-<unset>}"
  [ "$ACTUAL_GCP" = "$EXPECTED_GCP_ACCOUNT" ] || echo "WARN: expected $EXPECTED_GCP_ACCOUNT"
fi
sudo -v

echo "=== [2/6] Cleanly patch $WF_FILE (gate GCP auth + add GHCR login) ==="
git checkout -- "$WF_FILE"
python3 - <<'PY'
from pathlib import Path
import re

p = Path(".github/workflows/portable-oci-release.yml")
lines = p.read_text(encoding="utf-8").splitlines(keepends=True)

# 1. Ensure `packages: write` exists in every `permissions:` block
out = []
i = 0
while i < len(lines):
    line = lines[i]
    out.append(line)
    m = re.match(r"^([ \t]*)permissions:\s*$", line)
    if m:
        base_indent = len(m.group(1))
        block = []
        j = i + 1
        while j < len(lines):
            l = lines[j]
            if l.strip() == "" or l.lstrip().startswith("#"):
                block.append(l)
                j += 1
                continue
            if (len(l) - len(l.lstrip(" \t"))) > base_indent:
                block.append(l)
                j += 1
            else:
                break
        if not any(re.match(r"^[ \t]*packages:", b) for b in block):
            child_indent = m.group(1) + "  "
            for b in block:
                if b.strip() and not b.lstrip().startswith("#"):
                    child_indent = b[: len(b) - len(b.lstrip(" \t"))]
                    break
            out.append(f"{child_indent}packages: write\n")
        out.extend(block)
        i = j
        continue
    i += 1
lines = out

# 2. Scope step edits strictly to publish-multiarch-oci
gcp_if = "if: ${{ !startsWith(inputs.image_ref, 'ghcr.io/') }}\n"
gcp_targets = (
    "google-github-actions/auth@v2",
    "google-github-actions/setup-gcloud@v2",
    "Configure Artifact Registry auth",
)

pub_start = 0
for idx, l in enumerate(lines):
    if re.match(r"^[ \t]*publish-multiarch-oci:\s*$", l):
        pub_start = idx
        break

def add_gcp_if(step_lines):
    m = re.match(r"^([ \t]*)-\s+", step_lines[0])
    if not m:
        return step_lines
    key_indent = m.group(1) + "  "
    if any(re.match(rf"^{re.escape(key_indent)}if:", sl) for sl in step_lines[1:]):
        return step_lines
    return [step_lines[0], f"{key_indent}{gcp_if}"] + step_lines[1:]

new_lines = lines[:pub_start]
i = pub_start
ghcr_injected = any("docker/login-action@v3" in l for l in lines[pub_start:])

while i < len(lines):
    l = lines[i]
    m = re.match(r"^([ \t]*)-\s+(?:name:|uses:|id:|run:)", l)
    if m:
        step_indent = m.group(1)
        step_indent_len = len(step_indent)
        j = i + 1
        while j < len(lines):
            nxt = lines[j]
            if nxt.strip() == "":
                j += 1
                continue
            if (len(nxt) - len(nxt.lstrip(" \t"))) > step_indent_len:
                j += 1
            else:
                break
        step_block = lines[i:j]
        step_text = "".join(step_block)

        if not ghcr_injected and (
            "Build and push immutable multi-arch OCI image" in step_text
            or "docker/build-push-action@" in step_text
        ):
            new_lines.extend([
                f"{step_indent}- name: Login to GHCR\n",
                f"{step_indent}  if: ${{{{ startsWith(inputs.image_ref, 'ghcr.io/') }}}}\n",
                f"{step_indent}  uses: docker/login-action@v3\n",
                f"{step_indent}  with:\n",
                f"{step_indent}    registry: ghcr.io\n",
                f"{step_indent}    username: ${{{{ github.actor }}}}\n",
                f"{step_indent}    password: ${{{{ secrets.GITHUB_TOKEN }}}}\n",
            ])
            ghcr_injected = True

        if any(t in step_text for t in gcp_targets):
            step_block = add_gcp_if(step_block)

        new_lines.extend(step_block)
        i = j
        continue
    new_lines.append(l)
    i += 1

result = "".join(new_lines)
try:
    import yaml
    yaml.safe_load(result)
    print("YAML syntax check: OK")
except ImportError:
    print("PyYAML not installed; verify git diff below.")

p.write_text(result, encoding="utf-8")
PY

git diff "$WF_FILE"
if git diff --quiet "$WF_FILE"; then
  echo "ERROR: $WF_FILE was not modified!"
  exit 1
fi

echo "=== [3/6] Commit & push workflow fix ==="
git add "$WF_FILE" eco_finish_all.sh
git commit -m "fix(ci): gate GCP auth for GHCR pushes and add GHCR login"
git push origin main

echo "=== [4/6] Trigger new portable-oci-release.yml run & watch ==="
PREV_RUN_ID="$(gh run list \
  --repo "$REPO_SLUG" \
  --workflow portable-oci-release.yml \
  --branch main \
  --limit 1 \
  --json databaseId \
  --jq '.[0].databaseId // ""')"

gh workflow run portable-oci-release.yml \
  --repo "$REPO_SLUG" \
  --ref main \
  -f publish_image=true \
  -f image_ref="$IMAGE_REF" \
  -f vertex_enabled=false

NEW_RUN_ID=""
for _ in $(seq 1 15); do
  sleep 2
  CANDIDATE="$(gh run list \
    --repo "$REPO_SLUG" \
    --workflow portable-oci-release.yml \
    --branch main \
    --limit 1 \
    --json databaseId \
    --jq '.[0].databaseId // ""')"
  if [ -n "$CANDIDATE" ] && [ "$CANDIDATE" != "$PREV_RUN_ID" ]; then
    NEW_RUN_ID="$CANDIDATE"
    break
  fi
done
NEW_RUN_ID="${NEW_RUN_ID:-$PREV_RUN_ID}"
echo "Watching new run: $NEW_RUN_ID"
gh run watch "$NEW_RUN_ID" --repo "$REPO_SLUG" --exit-status || {
  echo "Run $NEW_RUN_ID failed; failed logs:"
  gh run view "$NEW_RUN_ID" --repo "$REPO_SLUG" --log-failed || true
}

echo "=== [5/6] Fix apt warning & install/upgrade nvidia-container-toolkit ==="
if [ -f /etc/apt/apt.conf.d/50unattended-upgrades.bak.2026-11-17 ]; then
  sudo mv /etc/apt/apt.conf.d/50unattended-upgrades.bak.2026-11-17 /var/backups/
fi

if [ ! -f /etc/apt/sources.list.d/nvidia-container-toolkit.list ]; then
  curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey \
    | sudo gpg --dearmor --yes -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
  curl -fsSL https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list \
    | sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' \
    | sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list >/dev/null
fi

sudo apt-get update -qq
sudo apt-get install -y nvidia-container-toolkit
nvidia-ctk --version
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker 2>/dev/null || true
docker compose version
docker info --format '{{json .Runtimes}}'

echo "=== [6/6] Local container & GPU passthrough check ==="
docker exec mcoreai-gcp-engine-local python3 --version || true
curl -sf http://127.0.0.1:18080/health && echo "" || true

NVIDIA_SMI="$(command -v nvidia-smi || ([ -x /usr/lib/wsl/lib/nvidia-smi ] && echo /usr/lib/wsl/lib/nvidia-smi) || true)"
if [ -n "$NVIDIA_SMI" ]; then
  "$NVIDIA_SMI" -L || true
  docker run --rm --gpus all nvidia/cuda:12.6.3-base-ubuntu24.04 nvidia-smi -L || true
else
  echo "No nvidia-smi found in PATH or /usr/lib/wsl/lib (confirm NVIDIA GPU + Windows driver on host)."
fi

echo "=== ALL DONE ==="
