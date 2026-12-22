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

## Monorepo operating model

The [AIS workspace manifest](../ais/workspace.json) declares components, provider profiles, and governance defaults. The suggested office and cloud checkout is `/opt/workplace/mcore-ai-panel`. The container uses `/workspace` for writable project state. The shell shows the MCore banner and AIS identity label. Registry publication and repository visibility are separate operator decisions.

| Workstream | Current evidence | Outstanding work or blocker |
| --- | --- | --- |
| Core and demos | The existing Python engine served Gemini, Groq and Cloudflare fixtures in loopback HTTP tests without credentials. | Validate the updated image on a clean Debian host, including workspace restore. This environment has no Docker executable. |
| Browser terminal | The repo contains an xterm.js prototype and a Rust echo gateway. | Build and verify the gateway and browser UI, then implement authenticated WebSocket sessions with a scoped PTY. Keep remote routing off until authentication, isolation and cleanup tests pass. This environment has no Cargo executable. |
| Drive and knowledge hub | SboxDrive and the knowledge-hub scaffold define folder-scoped retrieval. | Local fixture retrieval can proceed without credentials. Live retrieval and explicit writes need an authorized sandbox identity. |
| Providers and MCP | The manifest declares Gemini, Groq, Vertex, MCore MCP and Cloudflare profiles. Provider selection and switching are manual. | Complete and verify the live adapters when their credentials are available. Vertex remains deferred. |
| Edge | The optional `tunnel/` overlay is reserved for the portable box, with one active connector host. | Verify origin routing, DNS, TLS, Access and scoped API operations with approved Cloudflare configuration. SboxDrive keeps its own ingress. |
| Developer tools | The Dockerfile declares an optional `github-tools` target for GitHub CLI and Copilot. | Verify the target build and authorized sign-in on the intended host. |
| Reference and release | The project register links Blackbox and tracks OCI release prerequisites. | The Blackbox checkout returned 404. Continue with the current WebCLI sources. A signed release and private visibility change follow their own acceptance and authorization. |

The workspace agent should read the current manifest, project register, verified host evidence and authorized Drive excerpts before proposing actions. Start with read-only tools. Map every write, shell action or deployment request to its target, policy, and approving human. The manifest records defaults and intent. The executing service must enforce them before opening a live route.

## Package and script ownership

| Scope | Dependencies | Source and use |
| --- | --- | --- |
| Host preflight | Bash, Docker Engine with Compose v2, and access to the intended Docker context | Run `bash setup.sh --check` when checking an existing host. The separate `setup.sh --up` bootstrap can install prerequisites on Debian 13 if explicitly invoked. |
| Engine container | Debian 13.8 slim, Bash, CA certificates, Git, OpenSSH client/server and Python 3 | The [Dockerfile](../Dockerfile) installs packages inside the image build. Deploy an approved OCI digest to reuse the image on additional hosts. |
| Optional GitHub tools | Node.js 22, npm, GitHub CLI, libatomic1 and GitHub Copilot CLI | Use the existing Dockerfile `github-tools` target when needed. |
| Optional WebCLI | Next.js 15, xterm.js, Rust/Axum and optional Python 3.14/uv tooling | Keep manifests, lockfiles and build steps with the relevant service. See the [WebCLI integration contract](WEBCLI-INTEGRATION.md). |
| Optional cloud delivery | Cloudflare Tunnel connector for the approved route, Wrangler for the Worker repository, and Google credentials for Drive | Keep provisioning and deployment actions in their owning repositories and scripts. The engine can run locally without these. |

Keep the existing [bootstrap](../setup.sh), [operations guide](../ais/OPERATIONS.md) and [guarded NativeBox deployment script](https://chatgpt.com/library?file_id=libfile_4586ea1497808191b58fa431430235f5&account_id=personal) at their current locations. Reference other operator-supplied step scripts by their exact name and revision once identified. Use an existing approved image digest for host acceptance when available.

## Drive sandbox for AI work

Use [SboxDrive GDocs](https://github.com/aminul-du/sboxdrive-Gdocs) as the source for the sandbox application, deployment scripts and release history. Cloudflare Access protects the dedicated sandbox ingress. The sandbox backend uses a separately authorized Google identity scoped to the approved Drive folder. It returns selected excerpts with file ID and revision or modification time to the AI workspace. Require explicit authorization for writes. Keep the AI Panel and sandbox ingress independently configurable.

The planned credential-free acceptance path uses a local fixture corpus and records fixture provenance. A live acceptance run verifies origin health, Cloudflare Access denial and authorized access, folder-scoped Drive reads, and explicit write controls. The SboxDrive README records outstanding source recovery and deployment verification.

## Blackbox TerminalWeb reference

Use the user-owned Blackbox TerminalWeb configuration for design review of browser terminal behavior and operational layout once the source is available. Keep the portable WebCLI contract in its own gateway and service configuration. Verify authenticated WebSocket upgrade, approved origin, per-session workspace isolation, resize, disconnect cleanup and credential-free local operation before exposing a tunnel route. The linked Blackbox repository returned 404 during source lookup. The [project register](mcoreai-gcp-engine.md) supplies the available reference notes.

## Library continuity

Use the [Library requirements register](https://chatgpt.com/library?file_id=libfile_6a2c9951f9a88191a6d389089307fcdd&account_id=personal) for requirements R01–R17 and preserve the [Library index](https://chatgpt.com/library?file_id=libfile_12d168efada88191b0ebe3c19529045f&account_id=personal) as a pinned snapshot. Track each acceptance result against the owning repository, exact revision, target host class and test outcome. Keep credentials and raw Drive data out of the shared evidence. Back up persistent workspace state independently of Git, with a recorded restore test.

## Run the local demo

From the repository root, with Docker Compose available:

```bash
bash setup.sh --check
MCORE_ENABLE_DEMO=1 docker compose up -d --build --wait engine
curl -fsS http://127.0.0.1:18080/v1/demo/gemini -H 'Content-Type: application/json' -d '{"prompt":"Hello"}'
curl -fsS http://127.0.0.1:18080/v1/demo/groq -H 'Content-Type: application/json' -d '{"prompt":"Hello"}'
curl -fsS http://127.0.0.1:18080/v1/demo/cloudflare
```

Use the configured `MCORE_PORT` if it differs from 18080. These routes are disabled unless `MCORE_ENABLE_DEMO=1` is set in the engine environment.

Complete the local runtime and confirm each adapter boundary before live activation. A passing fixture records demo evidence only. Credentials, target-host access and deployment approvals are checked at live activation. Preserve approval holds and the requirements register in [the project report](mcoreai-gcp-engine.md).
