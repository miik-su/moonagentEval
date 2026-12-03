# Architecture

`miik-su/moonagent_eval` owns all public concrete types. Files partition responsibilities without creating artificial namespaces. This deliberately uses fewer packages than the conceptual plan, so public constructors and methods remain accessible through one import. `cli` owns host I/O and `examples/adapter` is an independent integration client.

```mermaid
flowchart LR
  JSONL --> Dataset
  Dataset --> Runner
  Factory --> Adapter
  Runner --> Adapter
  Adapter --> Observation
  Observation --> Trace
  Observation --> Assertions
  Observation --> ToolCheck
  Assertions --> Results
  ToolCheck --> Results
  Trace --> Results
  Results --> Metrics
  Results --> Baseline
  Baseline --> Regression
  Results --> Reports
```

The runner prevalidates limits and identity, creates a fresh adapter for each case/repetition, and passes deep JSON snapshots of input and accumulated history to each turn. Returned observations are also snapshotted so later adapter mutations cannot rewrite previous state/output/tool records. It checks the final output and final state via custom scorers, and all tool calls across turns. One adapter/scorer error produces one terminal error result; later independent cases still execute. Internal state goes Pending → Running → Passed/Failed/ExecutionError/Timeout, or Pending → Skipped. Pending/Running are never emitted as normal results.

Tool matching uses exact JSON argument equality for acceptance. Ordered matching uses dynamic programming so overlapping optional/required calls are not greedily misclassified. Independent occurrence matching supplies name/argument diagnostics and statistics; ordering remains a separate constraint. Unordered matching consumes every actual call; subsequence matching permits unrelated calls. Optional calls may be omitted, but do not license arbitrary extra calls in strict mode.

Trace events carry contiguous sequence numbers, nondecreasing relative time, input/tool/output turn boundaries, and one terminal event. A terminal slot is reserved even when the trace budget is exhausted. Skipped cases have no trace. The runner only knows per-turn adapter elapsed time; tool times are not separately measured.

Public reports redact payload string values and omit raw expectations and check messages. Applications may inspect detailed `CaseResult` values in memory. Baselines intentionally preserve raw definitions and observations to make comparisons exact, and must be stored privately. Baseline compatibility covers dataset identity/version, complete case definitions and limits; scorer code/version is the caller's responsibility.

There is no embedded scheduler, model API client or process manager. Execution is serial and deterministic. Synchronous adapters must provide their own cancellation, acquisition and cleanup. The framework never interprets recorded tool names as executable commands.

Design reference: [AgentEvals trajectory match modes](https://github.com/langchain-ai/agentevals#agent-trajectory-match), reviewed 2026-12-02. No upstream source code is incorporated. Local MoonHarness and MoonDevStack README descriptions were checked to keep process orchestration and development stacks out of this project.
