# MCore portable workspace architecture

The engine runs locally first in a Debian container on amd64 and arm64. Docker Compose is the shared runtime contract across workstation and approved cloud VMs. Bind the engine to loopback. Use a persistent workspace volume, a non-root process and a read-only root filesystem. Inject authorized credentials and host-specific settings at runtime.

| Component | Interface and responsibility | Acceptance evidence |
| --- | --- | --- |
| Core | Provider-independent health, request validation and workspace lifecycle | Credential-free startup, health, restart and restore from backup |
| Provider adapters | Gemini Developer API and Groq native requests, normalized output, explicit provider selection | Deterministic local fixtures, followed by opt-in live provider contract tests |
| Cloudflare delivery | Local fixture for tunnel-to-origin wiring. Live Tunnel and Access establish identity and routing, and Worker delivery runs from its owning checkout | Local origin probe, then approved Access denial, origin health, deployment and rollback evidence |
| WebCLI | Next.js/xterm.js client, authenticated Axum WebSocket gateway, isolated shell session, Python tooling | Tenant/session isolation, disconnect cleanup and audit events |
| Workspace and knowledge | Git for reviewed source, backup for workspace state, Library requirement IDs for traceability, scoped Drive adapter | Restore test, folder-scoped reads and consented writes |
| MCP and coding tools | Scoped tools through the approved MCP endpoint. Optional Goose runs with a bounded workspace and human approval for privileged actions | Discovery, read-only invocation and authorization denial |
| Observability | Separate local health, provider outcomes and cloud routing evidence. Redact credentials, request bodies and access tokens | Health, audit, routing and performance checks tied to a revision |
| Release | CI builds both architectures, smoke-tests the runtime and checks documentation. Approved release publishes a signed OCI index and deploys by digest | Same digest across target hosts, health evidence and rollback target |

The demo contract is `POST /v1/demo/gemini`, `POST /v1/demo/groq` and `GET /v1/demo/cloudflare`. The provider demos accept a JSON object with a nonempty string `prompt` and return a stable fixture with `mode: demo`. The Cloudflare response simulates routing and explicitly marks Tunnel, Access and Worker deployment as unverified. Demo requests make zero external API calls. The existing Gemini `POST /v1/generate` contract remains available when runtime credentials are configured.

## Run the local demo

From the repository root, with Docker Compose available:

```bash
MCORE_ENABLE_DEMO=1 bash setup.sh --up
curl -fsS http://127.0.0.1:18080/v1/demo/gemini -H 'Content-Type: application/json' -d '{"prompt":"Hello"}'
curl -fsS http://127.0.0.1:18080/v1/demo/groq -H 'Content-Type: application/json' -d '{"prompt":"Hello"}'
curl -fsS http://127.0.0.1:18080/v1/demo/cloudflare
```

Use the configured `MCORE_PORT` if it differs from 18080. These routes are disabled unless `MCORE_ENABLE_DEMO=1` is set in the engine environment.

Complete the local runtime and confirm each adapter boundary before live activation. A passing fixture records demo evidence only. Credentials, target-host access and deployment approvals are checked at live activation. Preserve approval holds and the requirements register in [the project report](mcoreai-gcp-engine.md).
