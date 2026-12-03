# Dataset, recordings, limits and baselines

## JSONL cases

One object per nonblank physical line, UTF-8 at the CLI boundary. Required: `id` (nonblank, at most 256 UTF-16 units) and `input` (any JSON value). A case also needs `expected_output`, nonempty `assertions`, or an explicit `expected_tool_calls` array unless skipped. Unknown keys and duplicate JSON object keys are rejected.

| Field | Meaning/default |
|---|---|
| `expected_output` | Optional typed JSON equality check; explicit null is a real expectation |
| `assertions` | Additional rule objects, all required to pass |
| `turns` | Additional turn inputs; final output is checked |
| `expected_tool_calls` | Ordered call expectations; default `[]` |
| `mode` | `strict` (default), `subsequence`, `unordered` |
| `allowed_tools` | Optional whitelist; omitted allows any, `[]` denies all |
| `skip` | Boolean, default false |

An expected call is `{"name":"weather","arguments":{"city":"Beijing"},"optional":false}`. `name`/`arguments` are required; `optional` defaults false. Parameters must match the complete JSON value, including extra fields. Count is expressed through repeated expectations. Strict/unordered modes reject extras; subsequence accepts extras while preserving expected order.

With default `expected_tool_calls: []` and strict mode, output-only cases also enforce no tool calls. Use subsequence mode if unrelated calls are acceptable. Whitelist checks remain active in every mode.

Rules:

```json
{"type":"equals","value":true}
{"type":"contains","value":"Beijing"}
{"type":"range","min":0,"max":100}
{"type":"field","path":["result","ok"],"value":true}
{"type":"all","rules":[{"type":"equals","value":2},{"type":"range","min":1,"max":3}]}
{"type":"any","rules":[{"type":"equals","value":2},{"type":"equals","value":3}]}
{"type":"not","rule":{"type":"equals","value":false}}
```

Numbers/booleans use `equals`; equality is type-sensitive and JSON objects are compared structurally. Range is inclusive and requires min ≤ max. Paths are arrays of literal object keys (empty path means root). Missing and null differ. Composite arrays cannot be empty; assertion nesting is at most 16, JSON nesting at most 32 for datasets. Arrays can be compared as whole values; index paths and regular expressions are not supported.

## Recorded observations

```json
{"case-id":[{"reply":{"output":"answer","calls":[],"state":null,"elapsed_ms":5,"tokens":null}}]}
```

The outer object maps case IDs to ordered steps. Each step contains exactly one of `reply`, `error` (string), `timeout: true`, or `echo_history: true`. A reply has required `output`, `calls`, `state`, `elapsed_ms`, plus optional `tokens` (integer or null). Call objects have `name`, `arguments`, `result`, `failed`. Elapsed time and tokens cannot be negative. `echo_history` returns the previous inputs/outputs as its output and the current input as state. Missing/exhausted scripts yield execution errors, never expected-answer synthesis.

## Budgets and metrics

Limits files contain all five integer fields shown in [limits.json](../examples/demo/limits.json). Input/output sizes count serialized UTF-16 units across the case; maximum input/output each 8,388,608, steps 1..1024, trace events 2..1024, timeout 1..86,400,000 ms. Steps count turns plus tool invocations. Input JSONL: ≤8 Mi UTF-16 units, ≤1 Mi per line, ≤10000 cases. Repeat is 1..100 with ≤10000 total results. CLI reads at most 16 MiB for data and 32 MiB for baselines, rejecting malformed UTF-8 and nonregular files.

Success = passed / all emitted results (including skipped/errors/timeouts). Tool accuracy = fully matching successful expected occurrences / required occurrences plus present optional occurrences. Argument accuracy = matching top-level expected argument fields / those fields; scalar or empty-object arguments count once. Exact argument/ordering compliance is also checked separately. Compliance = passed constraints / all emitted constraints; constraints after an early stop are not evaluated. Consistency = repetitions matching the first non-skipped behavior / subsequent non-skipped repetitions, comparing status, output/calls/state and check outcomes, excluding latency/tokens. Consistent failures remain failures.

Latency includes completed, observed Passed/Failed cases; P95 uses nearest rank. Missing telemetry is not estimated. A ratio with zero denominator has no value. Derived JSON optional record fields are omitted when absent; nested optional `Ratio.value` fields are also omitted. Int64 token totals use the toolchain's decimal-string JSON encoding. `CaseResult::score()` is an unweighted diagnostic fraction of passed emitted checks; errors/timeouts score zero and skips have no score. A score is not a substitute for terminal pass/fail (checks have different granularity); no weighted score or subjective judge is provided. The explicit JSON report `score` field is a number when present and `null` when absent.

## Baselines and exit codes

Schema 1 stores dataset identity/version, original complete definitions/limits and raw results. Use `--save-baseline` explicitly; baselines can contain secrets. Compatibility requires equal definitions; changing version alone is also incompatible. Comparisons match `[case_id,repetition]` identifiers and list regressions, recoveries, new failing rows, added/removed rows and success/tool deltas. Changing the dataset itself requires establishing a new baseline.

0: successful evaluation/comparison, including explicit skips. 1: failed/error/timeout result or regressed/new-failing/removed comparison row. 2: usage, data, incompatible baseline or I/O problem. Outputs are newly created files; no overwrite flag is provided. File options accept simple ASCII basenames inside a canonical `--root`; input symlinks escaping that root are rejected.
