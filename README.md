# MoonAgentEval

[中文说明](README.zh-CN.md) · [Examples](examples/README.md) · [Data format](docs/FORMAT.md) · [API](pkg.generated.mbti)

Evaluate an agent's answer **and the behavior that produced it**. MoonAgentEval is an original MoonBit library and offline replay CLI for deterministic assertions, tool-call validation, multi-turn traces and version regression gates. No model API key or external runtime service is required.

For example, an agent can answer “Beijing is sunny” while calling `get_weather(city="Shanghai")`. This framework fails that case even though the final answer matches.

## Quick start

Install the current [MoonBit toolchain](https://www.moonbitlang.com/download/). Development was validated with `moon 0.1.20261126`, `moonc v1.0.0-rc1+3c0520448`. The CLI uses the toolchain's built-in Wasm async filesystem support.

```sh
git clone https://github.com/miik-su/moonagentEval.git
cd moonagentEval
moon check --target wasm
moon run --target wasm cli -- run --root examples/demo --dataset cases.jsonl --recordings recordings.json --repeat 3 --format markdown
moon run --target wasm examples/adapter
```

The replay example produces 9/9 passes. These are synthetic, deterministic fixtures, not model-quality benchmark results. See [regression demo](examples/README.md) for an intentionally broken recording.

## Implemented

| Capability | Behavior |
|---|---|
| Dataset | Bounded JSONL, physical line diagnostics, duplicate/unknown field rejection |
| Assertions | Typed JSON equality, string contains, inclusive numeric range, object paths, all/any/not |
| Tools | Exact name/arguments, multiplicity, optional calls, strict/subsequence/unordered modes |
| Adapter | Public `AgentAdapter` trait, fresh factory per case/repeat, recorded and scripted simulations |
| Runner | Multi-turn history, custom final-state scorers, skip/error/timeout isolation |
| Guards | Allowed tools, cumulative input/output budgets, steps, trace and elapsed-time budgets |
| Traces | Lifecycle/sequence/time validation, JSON import/export, default payload-value redaction |
| Metrics | Success, tool/argument accuracy, compliance, repeat consistency, supplied latency/tokens |
| Regression | Private versioned baselines, exact definition/limit compatibility, regression/recovery detection |
| Reports | Redacted JSON, escaped Markdown, JUnit XML and CLI exit codes |

The synchronous adapter contract cannot forcibly cancel arbitrary adapter code. Adapters must enforce live I/O deadlines; the evaluator checks supplied elapsed time and recognizes explicit timeout errors. See [limitations](LIMITATIONS.md).

## Key validation

```sh
moon test --target wasm runner_test.mbt
moon test --target wasm security_test.mbt
moon test --target wasm regression_test.mbt
moon test --target wasm cli/arguments_wbtest.mbt
moon run scripts/smoke.mbtx
```

CI runs this focused set on Linux and Windows, without running the entire test suite. [Testing details](TESTING.md) distinguish local evidence from CI evidence.

## Library integration and project materials

Add this module as a local path dependency until a Mooncakes version is published. Implement `AgentAdapter::respond`, return structured observations, and call `run` with a factory that creates a fresh adapter. [Independent adapter](examples/adapter/main.mbt) demonstrates retained session state and a custom scorer; [tested library walkthrough](README.mbt.md) uses the same public API.

- [Architecture](ARCHITECTURE.md), [scope](SCOPE.md), [implementation ledger](docs/IMPLEMENTATION.md)
- [Application brief](docs/APPLICATION.md), [demo script](docs/DEMO.md), [release preparation](docs/RELEASE.md)
- [Security](SECURITY.md), [contributing](CONTRIBUTING.md), [third-party notices](THIRD_PARTY_NOTICES.md)

Apache-2.0. No Mooncakes publication or live-model evaluation is claimed by this source release.
