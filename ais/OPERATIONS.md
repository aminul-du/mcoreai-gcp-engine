# AIS portable operations

Run `bash setup.sh --check` from the checkout to validate the baseline. Run `bash setup.sh` to install absent Debian 13 Docker prerequisites when authorized and start the loopback engine. Set `MCORE_IMAGE` to an approved registry reference by immutable digest to select a prebuilt image. SSH, tunnel, Copilot and WebCLI remain separate from the default start. This does not grant a user membership in the Docker group.

## Package and component inventory

| Scope | Packages or runtime |
| --- | --- |
| Debian host bootstrap | Bash, Docker Engine and Compose v2. Debian packages: docker.io and docker-compose. Git and OpenSSH client are needed for an SSH-based checkout. |
| Core container | Bash, CA certificates, Git, OpenSSH client/server and Python 3. |
| Optional development | Python 3.14 with uv, Rust and Cargo with Axum, Node.js with Next.js 15 and xterm.js, GitHub CLI and Copilot. Python 3.14 and Axum are WebCLI targets and do not replace the core engine in this scaffold. |
| Optional cloud and networking | google-cloud-cli, awscli, bind9-dnsutils, curl, iproute2, iptables, iputils-ping, netcat-openbsd, OpenSSL and traceroute. Follow the main README for manual APT commands. |
| Optional data and inference | PostgreSQL with pgvector, PyTorch SLM, ONNX Runtime Web, Transformers.js, and LiteRT. Pin versions and model artifacts according to the target and verify them independently. |

## Initial administrator

The core container runs as `mcoreai`. Optional SSH currently uses public keys. A future WebCLI administrator enrollment must accept an installation-specific one-time secret through a protected local channel, store only an approved password hash, and require rotation before opening a terminal session. Never seed a shared default password or store a plaintext credential in Git, image layers, startup output or audit logs. Enrollment and forced rotation are acceptance gates for WebCLI and are not active in the core container.

## Pre-launch and failure triage

1. Check Compose syntax, runtime identity, `/health`, and a clean shutdown. Start external routes only after verifying the matching authorized and denied Access sessions.
2. Use `docker compose ps` and `docker compose logs --tail=150 engine` for failures. Record the commit, image digest, failing command, UTC timestamp and redacted error. Keep environment dumps, tokens and document contents out of the record.
3. Stage Nginx or Axum rate limiting after the search and publish routes exist. Verify that `/api/events/search` and `/api/tasks/publish` have their intended authentication, request limits and response status under burst load. Preserve client identity only from verified upstream proxies.
4. Tune SLM or anomaly thresholds against held-out data and document precision, recall and alert ownership. Benchmark pgvector HNSW settings on representative data and record recall, latency and memory before applying changes.
5. Verify provider access, Drive read scope, audit evidence, tunnel handover and backup recovery. Do not treat successful container startup as proof of these checks.
