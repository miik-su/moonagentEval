# Focused validation

Per user instruction, development and CI run necessary targeted tests only. The existence of a test file does not mean the full suite or every backend has been run.

Local environment: Windows, `moon 0.1.20261126 (ccd306a)`, `moonc v1.0.0-rc1+3c0520448`. `moon check --target wasm`, `moon check --target native`, Wasm CLI build and independent adapter example passed. `moon fmt` and `moon info --target wasm` regenerate formatting and public interfaces. One upstream deprecation warning is emitted for the explicit JSON nesting-depth parameter; the bound is retained intentionally.

| Key test | Evidence |
|---|---|
| `types_test.mbt` | Blank identity, invalid limits and terminal transitions |
| `dataset_test.mbt` | Duplicate/unknown/missing fields, malformed data, physical line position |
| `assertions_test.mbt` | Type-sensitive equality, range boundary, missing field and composites |
| `toolcheck_test.mbt` | Wrong arguments, repeated/optional calls, ordered/unordered/subsequence modes |
| `trace_test.mbt` | Lifecycle, roundtrip and payload-value redaction |
| `adapters_test.mbt`, `adapters_recording_test.mbt` | Session isolation, fault injection, nullable token ingestion |
| `runner_test.mbt` | Good/error/timeout isolation, missing tool despite correct answer, history, whitelist, trace cap |
| `metrics_test.mbt` | Empty denominators, missing telemetry and repeat consistency |
| `scoring_test.mbt` | Diagnostic score bounds, skip absence and terminal error treatment |
| `regression_test.mbt` | Persistence roundtrip, regressions/recoveries, incompatible definition/version |
| `reporting_test.mbt` | XML/Markdown escaping and raw-secret omission |
| `security_test.mbt` | Invalid nested negation, extra arguments, huge/cumulative budgets, cumulative timeout |
| `cli/arguments_wbtest.mbt` | Traversal and malformed options |
| `scripts/smoke.mbtx` | Real CLI success/regression, exit 0/1/2, traversal, overwrite protection, baseline report conversion |

Each initial module's key test was run during implementation. CI deliberately selects runner, security, regression and CLI argument tests plus the real CLI smoke. This provides a small critical path rather than a full-suite run. The smoke retains artifacts under a newly created system temp directory for inspection.

Reproduce the CI selection:

```sh
moon check --target wasm
moon test --target wasm runner_test.mbt
moon test --target wasm security_test.mbt
moon test --target wasm regression_test.mbt
moon test --target wasm cli/arguments_wbtest.mbt
moon build --target wasm cli
moon run scripts/smoke.mbtx
```

Synthetic demo: good replay repeat=3 yields 9 passed; broken replay yields 2 failed + 1 timeout; baseline comparison lists all 3 regressions. These are framework integration results, not estimates of any real agent's ability. [CI run 46882149105](https://github.com/miik-su/moonagentEval/actions/runs/46882149105) passed both Ubuntu and Windows jobs at commit `5244c33`; final documentation changes are checked separately. The tested README walkthrough passed. `moon package --list` passed and excluded ignored local baseline/report artifacts.
