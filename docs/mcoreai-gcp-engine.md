# mcoreai-gcp-engine

MCore AI Panel and ShorbornoAI portable development workspace. Owner AIS · MCORE-FDR-AIS-001. Review date 2026-12-22 (Asia/Dhaka).

<!-- BEGIN INDEX -->

**Contents**

- [Scope and decisions](#scope)
- [Architecture](#architecture)
- [Requirements and status](#requirements)
- [Evidence and related projects](#evidence)
- [কাজের শুরু ও সিদ্ধান্তের ধারাবাহিকতা](#working-start)
- [Codex-এর কাজের চেকলিস্ট](#codex-task-checklist)
- [Local-first development and Cloudflare delivery](#unified-development)
- [Maintain this library](#maintenance)
- [Scope review and remaining gaps](#completion-review)

**List of figures**

- [Figure 1 — Runtime and distribution flow](#runtime-flow)

**List of tables**

- [Table 1 — Requirements and completion evidence](#requirements-table)
- [Table 2 — Codex execution checklist and acceptance](#codex-task-table)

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
| R01 | Debian base, Compose YAML, amd64/arm64, same setup across office/home/AWS/GCP | Implemented in draft PR. PR revision `69e8b31` passed both builds and a single-platform non-root, read-only runtime smoke test. Cross-host runtime and digest reuse remain unverified. |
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
| R16 | Local-first, Docker-first where appropriate, optional Goose, multivendor/multicloud and authenticated MCore MCP | Operating model documented. Validate optional Goose and live MCP access on an approved host. |
| R17 | Cloudflare Worker GitHub Actions delivery, initial manual Wrangler deploy and tunnel evidence | Release requirements documented. Identify the owning Worker checkout, then implement and verify under existing deployment holds. |

<a id="evidence"></a>
## Evidence and related projects


- [PR revision `69e8b31` CI](https://github.com/aminul-du/mcoreai-gcp-engine/actions/runs/50991261927) passed amd64/arm64 builds and the single-platform UID/GID 10001:10001, read-only root filesystem, health and SIGTERM checks. The publication job was skipped.
- [Draft PR #2](https://github.com/aminul-du/mcoreai-gcp-engine/pull/2)
- [Implementation baseline ae7d9ac](https://github.com/aminul-du/mcoreai-gcp-engine/commit/ae7d9ac29cd628fb53412daabc84bb8e76f650bc)
- [Earlier successful Debian build and runtime check](https://github.com/aminul-du/mcoreai-gcp-engine/actions/runs/50980275478)
- [Blocked Artifact Registry release](https://github.com/aminul-du/mcoreai-gcp-engine/actions/runs/50973561505)
- [SboxDrive and Track 0](https://github.com/aminul-du/sboxdrive-Gdocs/tree/main/track0)
- [Colab sandbox target](https://colab.mcoreai.dev/tree/aisdu-env#clusters)
- [Blackbox TerminalWeb repository](https://github.com/aminul-du/mcore-ai-console-blackbox)
- [Historical MCore-AI-Panel.md](https://chatgpt.com/library?file_id=libfile_fdddcda513788191b390fac86609b797&account_id=personal)

<a id="working-start"></a>
## কাজের শুরু ও সিদ্ধান্তের ধারাবাহিকতা

এই ধারাবাহিকতা প্রায় এক ঘণ্টার বাংলা আলোচনা ও তার আগের Vertex release handoff থেকে সংকলিত। পর্যায়গুলো আলোচনার ক্রমে দেওয়া হয়েছে।

1. **শুরু — Vertex AI সমস্যা।** Gemini CLI-তে প্রথমে ADC সমস্যা ছিল। পরে `mcore-academy`-তে billing বন্ধ থাকায় Vertex inference আটকে যায়। Sandbox release-এর GitHub job আবার আলাদা সমস্যায় থামে। `ais-approval` থেকে WIF provider ইনপুট পায়নি।
2. **মূল কাজ নির্ধারণ।** AIS বোঝান, লক্ষ্য নিজের development-এর জন্য একই বক্স বাসা, অফিস ও AWS/GCP-তে চালানো। তাই তাৎক্ষণিক AI পথ Gemini Developer API, এবং port/config/identity রানটাইমে বদলানো যাবে। Vertex ও Cloud Run release এই লোকাল প্রবাহের পূর্বশর্ত নয়।
3. **Portable Linux box।** Debian 13.8 userspace, Docker/Compose, amd64 ও arm64, MCore banner, AIS label, non-root user, Bash/history ও persistent workspace। Office থেকে GitHub clone → local development → test → reviewed push। AWS VPS-এ অনুমোদিত SSH/SFTP transfer। Firewall, VLAN, interface ও VPN target host-এর অনুমোদিত scope-এ।
4. **Access ও continuity।** `/opt/workplace/mcore-ai-panel` checkout এবং বিদ্যমান GitHub SSH পরিচয়। AI Panel-এর একই hostname-এর জন্য একবারে একটি active connector। Drive sandbox-এর জন্য পৃথক development route/tunnel, Google Drive-এ নির্বাচিত ডকুমেন্ট ও agent recall। Git source বহন করবে, backup/restore volume-এর data বহন করবে।
5. **Developer ও browser tools।** Gemini-এর বিকল্প API হিসেবে Groq বিবেচনা, Bash-এর জন্য native `gh` ও Copilot, এবং আলাদা browser inference Track 0। WebCLI নতুন করে বানানোর জন্য পুরোনো খসড়া থেকে শুধু stack-এর নাম নেওয়া হয়েছে।
6. **শেষে pre-launch ও documentation।** এক কমান্ডের bootstrap, আলাদা error log, DNS-to-process evidence, live telemetry, API rate limits, PyTorch/pgvector tuning, release gates এবং dynamic ToC/LoF/LoT। Blackbox/TerminalWeb নোট causal context হিসেবে রাখা হয়েছে। সেটি নিজস্ব repo ও deployment evidence অনুসরণ করবে।

<a id="codex-task-checklist"></a>
## Codex-এর কাজের চেকলিস্ট

<a id="codex-task-table"></a>
**Table 2 — Codex execution checklist and acceptance**

| কাজ | সংশ্লিষ্ট অনুরোধ | অবস্থা ও সম্পন্ন হওয়ার প্রমাণ |
| --- | --- | --- |
| T01 · আলোচনা, অনুরোধ ও কাজের শুরু রেকর্ড | R01–R15 | সম্পন্ন। এই chronology, R-register এবং task checklist একই নথিতে আছে। |
| T02 · Digital library ও dynamic indexes | R15 | সম্পন্ন। Builder দিয়ে ToC/LoF/LoT তৈরি ও stale-index check। পরের আপডেটে একই requirement ID পুনর্ব্যবহার। |
| T03 · Portable Docker baseline ও bootstrap | R01–R03 | বেস ও আগের CI প্রমাণ আছে। Fresh Debian host-এ bootstrap, restart ও persistent data যাচাই বাকি। |
| T04 · SSH, network tools ও workspace continuity | R04–R05 | Config ও নির্দেশনা আছে। অনুমোদিত AWS host-এ login/transfer, backup/restore এবং প্রযোজ্য VLAN/firewall/VPN test বাকি। |
| T05 · Tunnel ও network evidence | R06, R11 | Compose overlay আছে। Token/hostname/Access policy দিয়ে single-active handover, unauthorized denial ও redacted network map যাচাই বাকি। |
| T06 · AI provider ও terminal workflow | R07 | Mock Gemini পাস। অনুমোদিত key দিয়ে Gemini, Groq fallback, GitHub CLI/Copilot login ও test-then-push flow বাকি। |
| T07 · WebCLI, Drive recall ও browser edge | R08–R10 | WebCLI design, Drive scaffold ও ONNX probe আছে। Authenticated shell, folder-scoped recall and consented writes, browser/device coverage বাকি। |
| T08 · Telemetry, API protection ও performance | R11–R12 | Live instrumentation, route rate limits, threshold evaluation, pgvector benchmark ও troubleshooting log বাকি। |
| T09 · Build, publish ও rollout evidence | R13 | পুরোনো dual-arch build পাস। WIF, approved registry publication/signing, exact-digest deployment ও target health যাচাই বাকি। |
| T10 · Blackbox cross-reference | R14 | কথোপকথনের নোট রেকর্ড হয়েছে। Blackbox-এর checkout, dev1 mapping ও deploy evidence আলাদা করে যাচাই বাকি। |
| T11 · Unified local API, Goose and MCore MCP | R16 | Guidance recorded. Pins, tool permissions and end-to-end verification are pending. |
| T12 · GitHub Actions Worker promotion and tunnel evidence | R17 | Design recorded. Workflow implementation and live verification are pending. |

<a id="unified-development"></a>
## Local-first development and Cloudflare delivery

Develop and verify the engine API and health checks on loopback first. Use Docker Compose for reproducible services and tests, and host-native tools where they simplify local iteration. Keep provider and deployment settings outside the application contract so that models, cloud platforms and deployment targets remain replaceable. The core local bootstrap must work with optional providers and remote tools unavailable.

Use [Goose Guides](https://goose-docs.ai/docs/category/guides/) as the upstream reference for an optional local coding agent. Capture supported provider configuration, reusable recipes, sessions, MCP roots, tool permissions, rate limits and local logging. Keep the agent workspace scoped and preserve existing human approval for writes, shell execution and deployment. Local execution of the agent can still use a remote model provider.

For a new Worker, the initial development week may use manual `npx wrangler deploy` in the authorized Worker checkout, with the environment explicit and the commit and deployment recorded. Afterward make GitHub Actions the routine release path in the repository that owns the Worker. PRs validate with the lockfile and without deployment credentials. An approved release job uses a pinned Wrangler version, scoped credentials and an explicit environment. Record commit SHA, workflow run, Worker version/deployment ID, hostname, smoke-test result and rollback target. Keep `HOLD_CF_DO_DEPLOY` active until authorized. [Cloudflare Workers GitHub Actions](https://developers.cloudflare.com/workers/ci-cd/external-cicd/github-actions/)

Track Cloudflare Tunnel connector health, DNS/Access, ingress and origin health alongside the Worker release record. The existing **`https://mcp.mcoreai.com/mcp`** Arena route is the MCP integration target to verify from the local workspace. Use a scoped MCP client and verify access denial, tool discovery and a benign read-only call. Record MCP and Worker versions independently of the tunnel connector. Current live route, client access and deployment behavior require target verification.

<a id="maintenance"></a>
## Maintain this library

Add each requirement once and update its row with commit, test or deployment evidence. In the repository, regenerate the three lists with `python3 scripts/build-doc-index.py`. Use `--check` in reviews to detect stale lists. Each indexed level-two or level-three heading and each numbered Figure or Table caption needs a preceding explicit Markdown anchor. Figures and tables are listed in document order.


<a id="completion-review"></a>
## Scope review and remaining gaps

Reviewed 22 December 2026, Asia/Dhaka. The working branch is `shorbornoai-portable-gemini` in draft PR #2. Status below refers to specific evidence. No production readiness claim is made.

| Requirements | Delivered and verified | Gap and reason |
| --- | --- | --- |
| R01–R03 · Portable core and bootstrap | Debian Compose, MCore identity, persistent workspace and no-install preflight. Revision `69e8b31` passed both architecture builds and one runtime smoke test. | Fresh Debian office/AWS/GCP startup, digest reuse, error-log acceptance and backup/restore require target-host tests. Docker is unavailable in the editing workspace. |
| R04–R05 · SSH and network | Optional SSH configuration and documented host diagnostics. | Host login, transfer, host-key continuity, VPN, VLAN and firewall verification require approved hosts and network scope. |
| R06 · Cloudflare Tunnel | Dedicated portable-box overlay and credential-free Cloudflare response fixture. | Active connector, DNS, Access, TLS and origin verification require access to the intended Cloudflare configuration. |
| R07 · Providers and GitHub tools | Gemini, Groq and Cloudflare fixtures passed loopback HTTP checks. The manifest defines explicit Gemini, Groq, deferred Vertex, MCore MCP and Cloudflare profiles. GitHub tools target exists. | Live Gemini, live Groq adapter, service account setup and GitHub CLI/Copilot authentication remain pending. Provider selection is manual. |
| R08 · WebCLI | Existing xterm.js frontend and Rust prototype. The Rust demo now binds to loopback, checks local browser origins, bounds WebSocket messages and sends fixed acknowledgments. | Rust compile and browser integration are unverified here. A real PTY, session lifecycle, remote identity and workspace isolation remain unimplemented. Keep this demo off public ingress. Blackbox lookup returned 404. |
| R09 · Drive and knowledge agent | Drive sandbox contract and read-only defaults. Local fake-document endpoint passed enabled and disabled HTTP checks. | Live Drive reads and writes need scoped Google authorization. Agent runtime, PyTorch option and executable policy enforcement remain design work. |
| R10 · Browser inference | Existing SboxDrive ONNX WASM probe referenced in the register. | Browser/device acceptance, WebGPU, Transformers.js and LiteRT remain pending. |
| R11–R12 · Telemetry and tuning | Evidence topology and requested rate-limit and benchmark targets documented. | DNS-to-process collection, alert thresholds, live dashboards and pgvector/PyTorch tuning require running services and representative data. |
| R13 · Release | SHA-256 inventory script passed binary, symlink and changed-commit checks. [CI inventory run](https://github.com/aminul-du/mcoreai-gcp-engine/actions/runs/50995007127) published an artifact for `167aaac`. | Exact-revision OCI signing, SBOM and deployment evidence remain pending. Registry publication requires the approved WIF configuration and release inputs. |
| R14 · Blackbox reference | Recorded in architecture as a design reference. | Direct source/configuration and dev1 binding remain unverified. |
| R15 · Repository and Library organization | README navigation and stack badges, machine-readable workspace manifest, and generated documentation index. | Library snapshot remains pinned to its original revision. Review repository visibility with the owner at the intended cutover. |
| R16 · Local API, Goose and MCP | Local API and explicit MCP profile documented. | Optional Goose execution and live authenticated MCP checks remain pending. |
| R17 · Worker release | Workflow ownership and promotion contract documented. | Implement delivery in the owning Worker repository and verify under the existing deployment hold. This draft does not publish or activate routes. |

Continue independent work when an environment, credential or source is unavailable. Record each outstanding item with the actual missing dependency before marking it verified.
