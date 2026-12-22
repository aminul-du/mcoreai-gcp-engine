# mcoreai-gcp-engine

MCore AI Panel and ShorbornoAI portable development workspace. Owner AIS · MCORE-FDR-AIS-001. Review date 2026-12-22 (Asia/Dhaka).

<!-- BEGIN INDEX -->

**Contents**

- [Scope and decisions](#scope)
- [Architecture](#architecture)
- [Requirements and status](#requirements)
- [Evidence and related projects](#evidence)
- [Maintain this library](#maintenance)

**List of figures**

- [Figure 1 — Runtime and distribution flow](#runtime-flow)

**List of tables**

- [Table 1 — Requirements and completion evidence](#requirements-table)

<!-- END INDEX -->

<a id="scope"></a>
## Scope and decisions

One Debian 13.8 user-space container definition for home, office and approved cloud VMs, targeting amd64 and arm64. The host supplies the kernel. The engine runs non-root on a read-only root filesystem with writable workspace and temporary storage. Keep credentials and host-specific identity/IP settings at runtime. Reuse one OCI index digest after approved publication. Use Git for reviewed source changes and backup/restore for files outside Git.

<a id="architecture"></a>
## Architecture

<a id="runtime-flow"></a>
**Figure 1 — Runtime and distribution flow**

```mermaid
flowchart TD
    Git["GitHub checkout"] --> Compose["Docker Compose"]
    Compose --> Engine["MCore engine and Bash"]
    Compose --> SSH["Optional inbound SSH"]
    Engine --> Gemini["Gemini Developer API"]
    Engine --> Workspace["Persistent workspace"]
    Access["Cloudflare Access"] --> Connector["Optional connector"]
    Connector --> Engine
```

<a id="requirements"></a>
## Requirements and status

<a id="requirements-table"></a>
**Table 1 — Requirements and completion evidence**

| ID | Requirement | Status and evidence |
| --- | --- | --- |
| R01 | Debian base, Compose YAML, amd64/arm64, same setup across office/home/AWS/GCP | Implemented in draft PR. Earlier lean Debian commit passed both builds and single-platform container smoke. Cross-host runtime and digest reuse remain unverified. |
| R02 | Fresh Debian single-command bootstrap and separate troubleshooting output | `setup.sh` exists with `--check` and `--up`, Compose validation and local health verification. Fresh host run and standalone error log remain unverified. |
| R03 | MCore banner, AIS identity, Bash, persistent history and workspace, existing GitHub SSH identity | Configuration exists. Host checkout path is `/opt/workplace/mcore-ai-panel`. AIS label is branding. Release signing is a separate check. |
| R04 | SSH client/server, AWS VPS transfer, host keys, service logs and restart | OpenSSH and optional loopback SSH service exist. Compose documents logs and restart. Live login, transfer and host handover are pending. |
| R05 | DNS/TLS/service diagnostics, container hosts mapping, firewall, interfaces, VLANs and VPN | Hosts overlay and manual tooling guidance exist. Keep network administration scoped to the intended host or namespace. Privileged runtime and VPN tests are pending. |
| R06 | Main AI Panel tunnel, one active connector across hosts, separate development/Drive tunnel | Main connector overlay and handover guide exist. Verify actual tunnel IDs, DNS, ingress, origin, Cloudflare Access and rollback before activating routes. Drive tunnel restoration is pending. |
| R07 | Gemini primary, Groq secondary, terminal GitHub CLI and Copilot | Gemini API route exists and was tested with a mocked response. GitHub tools build target exists. Real inference, Groq fallback and authenticated CLI workflow remain unverified or pending. Qoder and phone-call agent were removed from this scope. |
| R08 | Bilingual WebCLI using Next.js 15, xterm.js, Rust/Axum WebSockets and Python 3.14/uv tooling | Integration design exists. New gated WebCLI implementation and authentication/session tests are pending. Earlier drafts supplied technology choices. |
| R09 | Google Drive sandbox, document retrieval and supervised AI agent | Knowledge hub and agent scaffolds exist. Drive stores selected documents. Backend Drive identity and folder permissions are required independently of Cloudflare Access. Live retrieval, explicit writes and agent execution remain pending. |
| R10 | Track 0 browser inference with ONNX Runtime Web, Transformers.js and LiteRT | Standalone ONNX WASM probe committed in SboxDrive. Browser/Docker acceptance, WebGPU, Transformers.js and LiteRT pending. |
| R11 | Network map and dashboard, CPU/RAM/disk/network, API metrics, tokens, WebGPU/WASM, GPU/TPU, alerts/traces/audit | Track requested chain in `audit/evidence/network-map.json`: domain → DNS → proxy IP → tunnel ID → ingress → origin → process. Current branch evidence and live dashboard telemetry remain unverified. |
| R12 | Nginx/Axum rate limits, PyTorch CPU wheel setup, anomaly thresholds and pgvector HNSW tuning | Requested for pre-launch. Confirm service/model/data baselines first. Check route-level limits on `/api/events/search` and `/api/tasks/publish`; record HNSW recall/latency and alert outcomes. |
| R13 | Release checks for workflow/YAML/schema/GVK, Terraform/Kustomize/Kubernetes/RBAC, governance/OIDC, dependencies/licenses, SBOM and Cosign | Evidence must match the release commit. Apply only checks with corresponding assets. OCI publication previously stopped at missing WIF inputs. Signed digest and cloud rollout remain unverified. |
| R14 | Blackbox TerminalWeb, compose startup, Wrangler identity, deploy script and MCoreOS domains | Related repository. Validate independently before importing source or treating deployment notes as completed work. dev1 hostname and live binding require confirmation. |
| R15 | Digital library, dynamic ToC/LoF/LoT, cross-links and duplicate avoidance | This register owns the project documentation index. Earlier reports remain historical references. |

<a id="evidence"></a>
## Evidence and related projects

- [Draft PR #2](https://github.com/aminul-du/mcoreai-gcp-engine/pull/2)
- [Implementation baseline ae7d9ac](https://github.com/aminul-du/mcoreai-gcp-engine/commit/ae7d9ac29cd628fb53412daabc84bb8e76f650bc)
- [Earlier successful Debian build and runtime check](https://github.com/aminul-du/mcoreai-gcp-engine/actions/runs/50980275478)
- [Blocked Artifact Registry release](https://github.com/aminul-du/mcoreai-gcp-engine/actions/runs/50973561505)
- [SboxDrive and Track 0](https://github.com/aminul-du/sboxdrive-Gdocs/tree/main/track0)
- [Colab sandbox target](https://colab.mcoreai.dev/tree/aisdu-env#clusters)
- [Blackbox TerminalWeb repository](https://github.com/aminul-du/mcore-ai-console-blackbox)
- [Historical MCore-AI-Panel.md](https://chatgpt.com/library?file_id=libfile_fdddcda513788191b390fac86609b797&account_id=personal)

<a id="maintenance"></a>
## Maintain this library

Add each requirement once and update its row with commit, test or deployment evidence. In the repository, regenerate the three lists with `python3 scripts/build-doc-index.py`. Use `--check` in reviews to detect stale lists. Each indexed level-two or level-three heading and each numbered Figure or Table caption needs a preceding explicit Markdown anchor. Figures and tables are listed in document order.
