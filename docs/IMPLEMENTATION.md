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
