# Implementation and acceptance ledger

Source: the user-supplied “MoonAgentEval项目定位” plan. Its schedule is intentionally omitted. User-directed validation runs key tests only, never the full suite.

Each row is a substantive commit boundary, in dependency order:

1. Bootstrap module, scope and license.
2. Core cases, observations, results and validated limits.
3. JSONL parsing, strict fields, duplicate detection and line errors.
4. Typed and composable assertions.
5. Tool matching: strict, ordered subsequence, unordered, optional calls.
6. Trace lifecycle, validation, serialization and redaction.
7. Adapter and deterministic simulation with fault injection.
8. Runner, isolation, policy checks, multi-turn state and budgets.
9. Metrics, repeat consistency and latency.
10. Versioned baseline comparison and regression detection.
11. JSON, Markdown and JUnit reports.
12. Replay CLI, file boundaries and exit codes.
13. Runnable fixtures, adapter example and focused CI.
14. Documentation, application brief, API and final targeted verification.

Architecture: one public library package owns concrete types; cohesive source files separate responsibilities. A separate CLI package owns host I/O. This keeps the evaluation library usable without an OS or model SDK.

Reference design: [AgentEvals](https://github.com/langchain-ai/agentevals) documents strict/unordered/subset trajectory matching. We adopt the distinction between output and trajectory checks; no upstream source is copied. Local MoonHarness manages processes and MoonDevStack manages service stacks; neither responsibility belongs here.

## Delivery reconciliation, 2026-12-03

All fourteen implementation boundaries above now have concrete source, tests/examples or documentation. Additional commits fix cumulative budgets and nested-negation validation, and add an unweighted result diagnostic score. P0 and the listed P1 capabilities are implemented within the documented synchronous/offline scope. No live model service, sandbox or forced adapter preemption is claimed. The initial schedule was not used.

The conceptual module tree was consolidated into one public library package plus CLI and independent adapter example. Baselines are explicit private artifacts; report exports use a safe projection. Full-suite validation from the original plan was replaced by user-requested key tests and CLI smoke. No fake Issues/PRs or historical dates were created to manufacture development activity.

`TESTING.md` records the actual focused evidence. Source packaging was inspected; private local reports/baselines are ignored and excluded. The application brief, demo walkthrough and rendered one-page PDF are delivered in the repository. Mooncakes upload, tagged binary releases, registration forms and all P2 capabilities remain outside this source delivery.

## P2 continuation, 2026-12-04

The user subsequently authorized the remaining P2 implementation. Source 0.2.0 delivers the scoped P2 modules, runtime, CLI, examples and browser explorer listed in [P2.md](P2.md). The preceding paragraph records the historical 0.1.0 delivery, not the current feature set. Mooncakes upload, tagged binary releases and registration forms remain unperformed.
