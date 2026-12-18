#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# mcoreai-gcp-engine — Unified Isolated Vendor-Native Container + WIF + CI/CD
# Host: MCORE-FDR-AIS-001 | User: mcoreai | Dir: /home/mcoreai/mcoreai-gcp-engine
# ==============================================================================
export PROJECT_ID="project-12884862-2ba9-4048-b03"
export PROJECT_NUMBER="469173990872"
export BILLING_ACCOUNT="01FC75-BDE533-5D05E8"
export REGION="us-central1"
export REPO_NAME="mcore-sandbox-repo"
export SERVICE_NAME="mcore-sandbox-app"
export GITHUB_REPO="${GITHUB_REPO:-aminul-du/mcoreai-gcp-engine}"
export SA_NAME="github-cloudrun-deployer"
export SA_EMAIL="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"

echo "[1/5] Generating isolated vendor-native Dockerfile & app..."
cat <<'DOCKER' > Dockerfile
FROM python:3.12-slim
RUN useradd -m -u 10001 mcoreai
WORKDIR /app
COPY app.py .
USER mcoreai
EXPOSE 8080
CMD ["python3", "app.py"]
DOCKER

cat <<'APP' > app.py
from http.server import BaseHTTPRequestHandler, HTTPServer
import os

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(b'{"status":"ok","engine":"mcoreai-gcp-engine","region":"us-central1"}')

if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8080"))
    HTTPServer(("0.0.0.0", port), Handler).serve_forever()
APP

echo "[2/5] Configuring headless SSH deploy key for GitHub..."
mkdir -p ~/.ssh && chmod 700 ~/.ssh
if [ ! -f ~/.ssh/id_ed25519_mcore_cicd ]; then
  ssh-keygen -t ed25519 -C "mcoreai-gcp-engine@MCORE-FDR-AIS-001" -f ~/.ssh/id_ed25519_mcore_cicd -N ""
fi
if ! grep -q "Host github-mcore" ~/.ssh/config 2>/dev/null; then
  cat <<'SSHCFG' >> ~/.ssh/config
Host github-mcore
  HostName github.com
  User git
  IdentityFile ~/.ssh/id_ed25519_mcore_cicd
  IdentitiesOnly yes
SSHCFG
  chmod 600 ~/.ssh/config
fi

echo "[3/5] Verifying GCP Auth & Context (${REGION})..."
if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" | grep -q "@"; then
  gcloud auth login --no-launch-browser
fi
gcloud config set project "${PROJECT_ID}" >/dev/null
gcloud config set run/region "${REGION}" >/dev/null
gcloud config set artifacts/location "${REGION}" >/dev/null

echo "[4/5] Building & verifying local isolated Docker container (if Docker is running)..."
if command -v docker >/dev/null 2>&1; then
  docker build -t mcoreai-gcp-engine:local .
  docker rm -f mcoreai-gcp-engine-local >/dev/null 2>&1 || true
  docker run -d --name mcoreai-gcp-engine-local -p 127.0.0.1:18080:8080 --read-only mcoreai-gcp-engine:local
  sleep 1
  curl -sf http://127.0.0.1:18080/health && echo ""
else
  echo "WARNING: docker not found in PATH — skipped local container test."
fi

echo "[5/5] Writing GitHub Actions CI/CD workflow..."
cat <<'YML' > .github/workflows/deploy-cloudrun.yml
name: Deploy mcoreai-gcp-engine (us-central1)
on:
  push:
    branches: ["main"]
  workflow_dispatch:

env:
  PROJECT_ID: project-12884862-2ba9-4048-b03
  REGION: us-central1
  SERVICE_NAME: mcore-sandbox-app
  REPO_NAME: mcore-sandbox-repo

permissions:
  contents: read
  id-token: write

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: google-github-actions/auth@v2
        with:
          workload_identity_provider: ${{ secrets.WIF_PROVIDER }}
          service_account: ${{ secrets.WIF_SERVICE_ACCOUNT }}
      - uses: google-github-actions/setup-gcloud@v2
      - name: Build & Push via Cloud Build
        run: |
          IMAGE="${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPO_NAME}/${SERVICE_NAME}:${GITHUB_SHA}"
          gcloud builds submit --tag "${IMAGE}" --region="${REGION}" .
      - name: Deploy Scale-to-Zero Cloud Run
        run: |
          IMAGE="${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPO_NAME}/${SERVICE_NAME}:${GITHUB_SHA}"
          gcloud run deploy "${SERVICE_NAME}" \
            --image="${IMAGE}" \
            --region="${REGION}" \
            --platform=managed \
            --allow-unauthenticated \
            --min-instances=0 --max-instances=1 \
            --memory=256Mi --cpu=1 --quiet
      - name: Verify Live URL
        run: |
          URL=$(gcloud run services describe "${SERVICE_NAME}" --region="${REGION}" --format="value(status.url)")
          echo "LIVE_URL=${URL}"
          curl -sf "${URL}" && echo ""
YML

# ==============================================================================
# OPTIONAL: Uncomment these lines once ready to enable billing & provision WIF
# ==============================================================================
# gcloud beta billing projects link "${PROJECT_ID}" --billing-account="${BILLING_ACCOUNT}"
# gcloud services enable run.googleapis.com artifactregistry.googleapis.com cloudbuild.googleapis.com iam.googleapis.com iamcredentials.googleapis.com --project="${PROJECT_ID}"
# gcloud artifacts repositories create "${REPO_NAME}" --repository-format=docker --location="${REGION}" --project="${PROJECT_ID}" || true
# gcloud iam service-accounts create "${SA_NAME}" --display-name="GitHub Actions Cloud Run Deployer" --project="${PROJECT_ID}" || true
# for ROLE in roles/run.admin roles/artifactregistry.writer roles/cloudbuild.builds.editor roles/iam.serviceAccountUser; do
#   gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${SA_EMAIL}" --role="${ROLE}" >/dev/null
# done
# gcloud iam workload-identity-pools create "github-pool" --location="global" --project="${PROJECT_ID}" || true
# gcloud iam workload-identity-pools providers create-oidc "github-provider" \
#   --location="global" --workload-identity-pool="github-pool" \
#   --attribute-mapping="google.subject=assertion.sub,attribute.actor=assertion.actor,attribute.repository=assertion.repository" \
#   --attribute-condition="assertion.repository == '${GITHUB_REPO}'" \
#   --issuer-uri="https://token.actions.githubusercontent.com" --project="${PROJECT_ID}" || true
# gcloud iam service-accounts add-iam-policy-binding "${SA_EMAIL}" \
#   --role="roles/iam.workloadIdentityUser" \
#   --member="principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/github-pool/attribute.repository/${GITHUB_REPO}" \
#   --project="${PROJECT_ID}"

echo ""
echo "============================================================"
echo " LOCAL BOOTSTRAP COMPLETE: /home/mcoreai/mcoreai-gcp-engine"
echo " SSH PUBLIC KEY (add to GitHub Deploy Keys with write):"
cat ~/.ssh/id_ed25519_mcore_cicd.pub
echo " WIF_PROVIDER:        projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/github-pool/providers/github-provider"
echo " WIF_SERVICE_ACCOUNT: ${SA_EMAIL}"
echo "============================================================"
