# AIS Development Agent

AIS owns the trusted skill catalog. Gemini and Groq are selectable model providers. They receive only the minimum context selected for the task and approved for that provider.

The agent should resolve applicable skills before a task, retrieve authorized Drive excerpts through the Knowledge Hub, and attach provenance to its result. Keep repository-owned skill definitions separate from untrusted Drive content. Model output proposes changes. Local tests and review determine acceptance. The default manifest grants no tool execution and no document writes.

Before promoting this scaffold, test skill selection, denied document access, stale revisions, replay after a provider failure, secret redaction, and rejection of instructions embedded in fetched documents. A provider failure must never broaden data access or silently send private context to a second provider.
