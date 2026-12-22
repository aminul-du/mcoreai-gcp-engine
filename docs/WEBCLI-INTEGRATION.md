# MCore WebCLI integration

Run the browser UI and gateway as separate services in the existing portable Compose deployment. This document records the integration contract for importing the previously working source.

| Component | Intended role |
| --- | --- |
| Python 3.14 and uv | Optional development tooling. Commit the dependency lockfile and verify that existing dependencies support Python 3.14 before changing the engine runtime. |
| Rust and Axum | WebSocket gateway for authenticated terminal sessions, restricted to a non-root workspace shell. |
| Next.js 15 and xterm.js | Bangla and English browser terminal UI. Pin the supported patch and dependencies in the lockfile after recovering the source. |
| Docker Compose | Explicit WebCLI overlay started under the existing host checkout. Keep the ordinary engine startup independent of this overlay. |

The edge verifies Cloudflare Access and the gateway validates the access assertion and approved origin before upgrading a WebSocket. An authenticated session is limited to its assigned workspace, with inactivity expiry and cleanup on disconnect. Keep the Docker socket, host root filesystem, and host credentials out of the gateway and shell. Authorized provider identities and secrets are injected separately. Keep tokens and private keys out of source, terminal history and diagnostics.

Verify successful and denied logins, WebSocket reconnect, terminal resize, Bash identity, test execution, and shutdown on each supported host. Test the intended tunnel hostname and confirm that the UI does not expose files or command sessions across users.

The supplied description names a Base64 command but contains no encoded payload or recovered source. Review decoded files in an isolated directory before importing or executing them. Validate package lockfiles, Compose configuration and shell syntax. Base64 encoding provides no completeness or integrity guarantee by itself.
