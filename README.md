# ShorbornoAI Google development container

The same Dockerfile and Compose configuration run on Linux amd64 and arm64 hosts with Docker. The app exposes the existing health check and a Gemini Developer API endpoint. Use your own authorized Google AI Studio project key per machine or account. Runtime credentials travel separately from the image.

## Clone and start

Use Docker with Compose v2. From the checkout in Bash, set your key through hidden input and select a model available to your project and tier.

```bash
read -r -s -p 'Gemini API key: ' GEMINI_API_KEY && export GEMINI_API_KEY
printf '\n'
read -r -p 'Gemini model ID: ' GEMINI_MODEL && export GEMINI_MODEL
docker compose up -d --build
curl -fsS http://127.0.0.1:18080/health
curl -fsS http://127.0.0.1:18080/v1/generate \
  -H 'Content-Type: application/json' \
  -d '{"prompt":"Reply with exactly OK."}'
```

A successful generation returns the provider, model and response text. A health response verifies process availability independently of Gemini. Use `docker compose exec engine sh` for the development container terminal, `docker compose logs engine` for logs, and `docker compose down` to stop. The container runs as UID/GID 10001 with a read-only root filesystem and a temporary /tmp. Keep project changes in your host Git checkout or a separately managed workspace.

## Reuse the image without rebuilding

Once an approved registry contains a multi-platform release, use its exact OCI index digest.

```bash
export MCORE_IMAGE='registry.example.org/team/engine@sha256:REPLACE_WITH_RELEASE_DIGEST'
docker compose pull engine
docker compose up -d --no-build
```

Docker selects the matching platform image under that index. For an approved AWS Linux host with Docker and Compose, use the same configuration and inject the host's own runtime credentials. Access the loopback service over an authorized private connection. Keep Git and the image registry as the handoff points between machines. The existing Google Artifact Registry release still requires its approved WIF setup. This runtime needs no Vertex setup.

Keep provider keys out of Git, image layers and browser code. For shared hosting, place the inference endpoint behind authentication and access controls. Follow each provider's terms and project quotas.
