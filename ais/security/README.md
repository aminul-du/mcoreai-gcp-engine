# AIS container and agent security alignment

**Scope:** MCore AI Panel engine, optional SSH and tunnel connectors, planned WebCLI, and AIS agent/Drive boundary. The active engine manifest and its release evidence are different from the agent and WebCLI designs. Track evidence per deployed commit and host.

| Reference | AIS controls and evidence |
| --- | --- |
| NIST CSF 2.0 | Govern: owner, deployment approval and exceptions. Identify: image, routes, dependencies and assets. Protect: least privilege, runtime secrets and approved identities. Detect: redacted logs and monitoring. Respond: disconnect tunnel, revoke tokens and contain incidents. Recover: restore data and verify the previous known-good release. |
| SOC 2 Trust Services Criteria | Security and Confidentiality: access reviews, authorized document scope, secrets and redaction. Availability: smoke tests and tested restore. Processing Integrity: input validation, provenance and explicit unknowns. Privacy: define the applicable personal-data scope and retention before processing it. Formal audit evidence is separate. |
| ISO/IEC 27001 | Maintain an ISMS scope, risk register, risk treatment and control applicability decisions. Retain ownership and operating evidence for selected measures. Certification requires an external process. |
| OWASP Agentic Security | Trusted skills must come from reviewable sources. Fetched Drive material remains untrusted data. Restrict tools, identities and destinations. Require explicit approval for writes or consequential commands. Prohibit implicit forwarding of private content across model providers. Log provenance and decisions without disclosing keys or document contents. |

## Release validation

1. Run `docker compose config --format json | python3 ais/security/verify_compose.py` with shell pipefail enabled. The verifier reports control outcomes without dumping environment values. It checks only the core engine's rendered Compose policy.
2. Verify runtime UID/GID, read-only root filesystem, capability drops, loopback binding and a clean shutdown against the exact image. Record digest, architecture and the CI or host result.
3. Before enabling external access, test authorized and unauthorized sessions at the intended hostname. Verify opt-in SSH independently. Use approved runtime identities and keep credentials outside version control.
4. Before enabling the AIS agent, demonstrate denied Drive access, untrusted instruction handling, tool and write approval, provider data boundaries and redacted audit output.
5. Before rollout, record the secured rollback path and verify data recovery. Retain the results and close or explicitly accept outstanding risk.

The linked controls are an alignment baseline. Live WebCLI, live AIS agent, Drive scope, external Access verification, incident drills and certification outcomes are not established by the Compose verifier.

## Official references

- [NIST Cybersecurity Framework 2.0](https://www.nist.gov/cyberframework)
- [AICPA Trust Services Criteria](https://www.aicpa-cima.com/resources/download/2017-trust-services-criteria-with-revised-points-of-focus-2022)
- [ISO/IEC 27001](https://www.iso.org/standard/27001)
- [OWASP GenAI Security Project](https://genai.owasp.org/)
