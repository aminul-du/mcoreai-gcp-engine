# ShorbornoAI console release

Target project `project-12884862-2ba9-4048-b03`, region `us-central1`. Keep the Worker domain active until public acceptance.

1. Configure ais-approval with WIF_PROVIDER and WIF_SERVICE_ACCOUNT secrets and CONSOLE_RUNTIME_SA variable. Restrict federation to this repository, environment and main. The deployer needs Cloud Build submission and log access, Artifact Registry read, Cloud Run deployment and invocation, actAs on the dedicated runtime account and permission to mint ID tokens for the deployer. The build account needs write on the regional mcore Docker repository. Verify project billing and APIs first.
2. Run ShorbornoAI console on GCP on main. The manual workflow builds only apps/webcli, checks the tagged private revision and promotes it. First creation has no previous revision. Later post-promotion page failures attempt to restore the previous 100% revision. Inspect job summary and Cloud Run traffic if interrupted. Pin tested dependencies and image digests before public release.
3. Route HTTPS through an authenticated load balancer with IAP and authorized invoker access. Route /ws to the authenticated gateway, not the Next.js page. Test denied access, session isolation, reconnect and both UI languages on staging. A page check alone cannot certify the gateway.
4. Verify a real Qwen request with a bounded test prompt and record latency and model ID before enabling inference. No GPU is created here.
5. Verify certificate, host routing and rollback on staging. Record the Worker custom domain and existing DNS before replacing the binding. After cutover check console.shorbornoai.com, login, WS and inference externally. Restore previous Worker binding and DNS on failure. Never publish tokens in evidence.
