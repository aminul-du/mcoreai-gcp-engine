# MCore | ShorbornoAI Portable Workspace

*Engineering Intelligence for the World.*

![Runtime: Debian](https://img.shields.io/badge/Runtime-Debian-A81D33)
![Gateway: Rust](https://img.shields.io/badge/Gateway-Rust-CE422B)
![Engine: Python](https://img.shields.io/badge/Engine-Python-3776AB)
![Integrity: SHA-256](https://img.shields.io/badge/Integrity-SHA--256-167D64)

A local-first development box for office, home and approved cloud hosts. The portable core runs Python in Debian with Docker Compose. Rust owns the planned browser terminal gateway, and separate profiles identify vendor-native services.

| Navigate | Purpose |
| --- | --- |
| [Architecture and readiness](docs/PORTABLE-ARCHITECTURE.md) | Runtime boundaries, demo commands, evidence and blockers |
| [Workspace manifest](ais/workspace.json) | MCore identity, component paths, provider profiles and governance defaults |
| [WebCLI](docs/WEBCLI-INTEGRATION.md) | Browser terminal, Rust WebSocket gateway and Python service |
| [Knowledge Hub](ais/knowledge-hub/README.md) | Scoped Google Drive sandbox and document provenance |
| [Tunnel](tunnel/compose.yaml) | Optional Cloudflare connector overlay |
| [File integrity](#file-integrity) | Commit-specific SHA-256 inventory and verification |
| [Requirements and Library index](docs/mcoreai-gcp-engine.md) | Decisions, implementation checklist and sources |

## File integrity

The [integrity workflow](.github/workflows/file-integrity.yml) uploads a JSON inventory named for the exact commit it checks. Each tracked Git blob has a SHA-256 digest. Symlink entries hash their stored link target. Submodule entries record their pinned commit IDs separately.

```bash
python3 scripts/file-integrity.py HEAD > /tmp/mcore-file-integrity.json
python3 scripts/file-integrity.py --check /tmp/mcore-file-integrity.json HEAD
```

Verify a release inventory against its recorded commit and a trusted copy of the inventory. The checker reads committed Git objects. Use `git status --short` to inspect uncommitted changes.

## Local demo

Use an existing Docker Engine with Compose v2. The preflight only checks host requirements. Runtime image dependencies are installed inside the Docker build.

```bash
bash setup.sh --check
MCORE_ENABLE_DEMO=1 docker compose up -d --build --wait engine
curl -fsS http://127.0.0.1:18080/health
curl -fsS http://127.0.0.1:18080/v1/demo/knowledge
```

Gemini, Groq and Cloudflare demo probes are listed in the [architecture guide](docs/PORTABLE-ARCHITECTURE.md#run-the-local-demo). The knowledge demo returns a local document fixture with a source ID and revision. These demos use no provider credentials.

## Connect live Gemini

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

A successful generation returns the provider, model and response text. A health response verifies process availability independently of Gemini. Open the MCore Bash terminal with `docker compose exec -w /workspace engine bash --rcfile /app/mcore.bashrc -i`. It prints the MCore identity and founder signature label. The label identifies the workspace and conveys no release attestation. The container runs as UID/GID 10001 with a read-only root filesystem, temporary /tmp, and a persistent local named volume at /workspace. Use `docker compose logs engine` for logs and `docker compose down` to stop. Keep cross-machine project changes in Git. The named volume is local to each Docker host.

## Reuse the image without rebuilding

Once an approved registry contains a multi-platform release, use its exact OCI index digest.

```bash
export MCORE_IMAGE='registry.example.org/team/engine@sha256:REPLACE_WITH_RELEASE_DIGEST'
docker compose pull engine
docker compose up -d --no-build
```

Docker selects the matching platform image under that index. For an approved AWS Linux host with Docker and Compose, use the same configuration and inject the host's own runtime credentials. Access the loopback service over an authorized private connection. Keep Git and the image registry as the handoff points between machines. The existing Google Artifact Registry release still requires its approved WIF setup. This runtime needs no Vertex setup.

Keep provider keys out of Git, image layers and browser code. For shared hosting, place the inference endpoint behind authentication and access controls. Follow each provider's terms and project quotas.

Git and the OpenSSH client are available in the shell. Use your own approved SSH identity and verified host keys for authorized destinations. Cloudflare Access, a web terminal, VPN profiles and backup targets require separate configuration for the actual hosts and accounts.

Bash history is kept in the local workspace volume. Enter credentials through hidden prompts or an approved credential agent. For a host whose SSH identity and host key you have already provisioned, use `ssh user@host` to connect or `scp ./file user@host:/approved/path/` to transfer a file from the shell. Check service output with `docker compose logs engine` and restart the engine from the Docker host with `docker compose restart engine`.

## Debian tooling and inbound SSH

The Debian 13.8 image installs the runtime essentials for Python, Bash, Git and both SSH roles. Cloud and diagnostic packages are optional additions. The default engine drops capabilities. Installing networking tools does not grant permission to change interfaces, VLANs or firewall rules. Configure host networking separately and test any authorized network-admin profile on its intended host.

Opt in to inbound SSH using an existing **public** authorized-keys file. The listener is published on the Docker host's loopback only. The SSH service stores its identity in a separate volume and shares the workspace with the engine. Password login, root login and SSH forwarding are disabled.

```bash
export MCORE_SSH_AUTHORIZED_KEYS=/absolute/path/to/authorized_keys
docker compose --profile ssh up -d --build
docker compose logs ssh
ssh-keygen -lf <(docker compose exec -T ssh cat /var/lib/mcore-ssh/ssh_host_ed25519_key.pub)
ssh -p 2222 mcoreai@127.0.0.1
```

Compare the client's host-key prompt to the fingerprint from the Docker host. Supply cloud credentials only at runtime under the account and project approved for the work.

## Host workspace, network checks, and existing Cloudflare tunnel

Run `bash bootstrap-workplace.sh` from a host session with access to GitHub. It uses the host user's existing SSH identity and checks out this branch at `/opt/workplace/mcore-ai-panel`. It leaves an existing matching checkout intact. Use host Git for push over the existing identity unless you have deliberately provisioned a separate short-lived credential or agent for your container. Keep private keys out of the container image and Git.

| Check | Command |
| --- | --- |
| Engine or SSH service state | `docker compose ps` |
| Logs / restart | `docker compose logs --tail=100 engine` / `docker compose restart engine` |
| Addresses, routes, listeners | `ip -br addr`, `ip route`, `ss -lnt` |
| Name resolution and DNS | `getent hosts NAME`, `dig NAME` |
| Known service endpoint | `curl -fsS URL` or `nc -vz HOST PORT` |
| TLS identity | `openssl s_client -connect HOST:443 -servername HOST -verify_hostname HOST -verify_return_error` |
| Tunnel status | `docker compose -f compose.yaml -f tunnel/compose.yaml ps cloudflared` |

Commands that run inside the container can be entered in the MCore Bash terminal. For static container hostname entries, set `MCORE_HOST_ALIAS` and `MCORE_HOST_IP` and use `docker compose -f compose.yaml -f compose.hosts.yaml up -d`. Docker adds the mapping to the container's `/etc/hosts`. Host DNS and host `/etc/hosts` remain independently managed.

The deployment uses your existing remotely managed Cloudflare tunnel, identified by its connector token. On Cloudflare, configure the intended hostname and an Access policy for your authorized users, and map the hostname to `http://engine:8080`. The existing app serves health and inference endpoints. The tunnel setup does not add a browser terminal. Use a separate hostname and dedicated authenticated origin if a web terminal is introduced later.

Place the existing tunnel token in `/opt/workplace/mcore-ai-panel/tunnel/token` outside Git and make it readable only to the deployment principal and the connector runtime. For a Docker-managed file mount, set file ownership to the connector's UID as well as restricting permissions. Alternatively set `MCORE_TUNNEL_TOKEN_FILE` to the protected path already managed by the host. Start the connector explicitly from the checkout:

```bash
docker compose -f compose.yaml -f tunnel/compose.yaml up -d
docker compose -f compose.yaml -f tunnel/compose.yaml logs cloudflared
```

Use this connector only where every ingress origin on that named tunnel is reachable as configured. A connector joins the existing tunnel and may receive traffic for its other configured routes. Validate the intended hostname with an authorized Access session and an unauthorized session before relying on external access.

### Move the same hostname between hosts

1. Commit and push completed source changes. Back up any workspace files that are outside Git and needed on the next host. Docker named volumes and SSH host keys belong to their local host.
2. On the destination, bring up the engine without the tunnel and verify the local health endpoint. Provision that host's own API, Git and SSH credentials as applicable.
3. Stop the connector on the old host with `docker compose -f compose.yaml -f tunnel/compose.yaml stop cloudflared`. Check Cloudflare for any other connectors on the same tunnel and account for all routes on that tunnel before changing the active host.
4. On the destination, start the connector with `docker compose -f compose.yaml -f tunnel/compose.yaml up -d cloudflared`. Confirm the active connector and verify the same hostname through Cloudflare Access. If the destination fails, stop its connector before restarting the previous one.

The public hostname follows the active Cloudflare connector. If multiple connectors for the same tunnel are active, Cloudflare can send traffic to more than one host. That is unsuitable for single-host workspace state. Verify the destination has the applicable project data before switching.


## Optional operator packages

The regular engine is read-only. Use a disposable root shell to try optional packages manually. After exiting, the disposable container is removed. To reuse those packages across machines, put the same apt commands in your own local derived Dockerfile instead of modifying the running engine.

~~~bash
docker compose build engine
docker run --rm -it --user 0 --entrypoint /bin/bash shorbornoai-google-engine:dev

# Inside the disposable shell
apt-get update
apt-get install -y --no-install-recommends \
  awscli bind9-dnsutils curl iproute2 iptables iputils-ping \
  net-tools netcat-openbsd openssl traceroute
~~~

For Google Cloud CLI, add Google's scoped APT key and repository inside the authorized shell:

~~~bash
apt-get install -y --no-install-recommends curl gpg
curl -fsS https://packages.cloud.google.com/apt/doc/apt-key.gpg -o /tmp/google-cloud.gpg
gpg --dearmor -o /usr/share/keyrings/google-cloud.gpg /tmp/google-cloud.gpg
printf '%s\n' 'deb [signed-by=/usr/share/keyrings/google-cloud.gpg] https://packages.cloud.google.com/apt cloud-sdk main' \
  > /etc/apt/sources.list.d/google-cloud-sdk.list
apt-get update
apt-get install -y --no-install-recommends google-cloud-cli
~~~

The SSH server and client already ship in the base. Cloudflare uses the separate vendor-provided connector image. Rust compiler and Cargo can be added in a derived development image once versions are selected. A web terminal needs its own authenticated application.

## GitHub CLI and Copilot from MCore Bash

The optional GitHub development build uses GitHub's `gh` CLI from Debian and `@github/copilot` on Node.js 22. From the host's `/opt/workplace/mcore-ai-panel` checkout:

```bash
cd /opt/workplace/mcore-ai-panel
docker compose -f compose.yaml -f compose.github.yaml up -d --build engine
docker compose -f compose.yaml -f compose.github.yaml exec -w /workspace engine bash --rcfile /app/mcore.bashrc -i

gh --version
copilot --version
gh auth login
gh auth status
copilot
```

Use your approved account to sign in. Copilot access depends on the signed-in account and its policy. The optional profile uses temporary configuration directories for CLI credentials. Normal image builds continue to use the lean runtime target. Existing host Git over SSH can be used independently.
