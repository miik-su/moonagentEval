# MoonAgentEval

[中文说明](README.zh-CN.md) · [Examples](examples/README.md) · [Data format](docs/FORMAT.md) · [API](pkg.generated.mbti)

Evaluate an agent's answer **and the behavior that produced it**. MoonAgentEval is an original MoonBit library and CLI for deterministic assertions, tool-call validation, multi-turn traces and version regression gates. Offline replay requires no model API key. Source 0.2.0 adds optional live models, independent judges, remote workers and a browser explorer.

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
| Live runtime | Bounded OpenAI-compatible HTTPS transport, real cooperative deadlines and concurrency |
| Scoring | Versioned MoonBit plugins, weighted evidence and a separate subjective judge |
| Teams and safety | Participant attribution, required handoffs, member permissions, literal leak/loop checks and seeded attacks |
| Performance | P50/P95/P99, histograms, measured-wall throughput and explicit performance gates |
| Distributed | Authenticated workers, assigned-case shards, local verification of passing claims and failure isolation |
| Browser explorer | MoonBit compiled to JavaScript, local report import, filtering, charts and trace inspection |

The synchronous adapter cannot forcibly cancel arbitrary code. The async runtime can cancel cooperative I/O and measures elapsed time; neither API is a CPU/process sandbox. Chat Completions tool calls are recorded as requests and never automatically executed. See [limitations](LIMITATIONS.md).

## P2 workflows

```sh
moon run scripts/p2-smoke.mbtx
moon run --target wasm cli -- team --root examples/p2 --spec team.json --events team-events.json
moon run scripts/build-web.mbtx
```

The P2 smoke uses actual local HTTP servers and the real CLI, including independent judging, two shards, policies and failure gates. It makes no paid provider calls. Open `web/dist/index.html` after building, or run `moon run scripts/preview-web.mbtx`. Browser import stays local.

[P2 usage/configuration](docs/P2-USAGE.md) covers environment-only keys, provider setup, worker deployment and public APIs. [P2 ledger](docs/P2.md) maps each capability to its implementation.

## Key validation

```sh
moon test --target wasm runner_test.mbt
moon test --target wasm security_test.mbt
moon test --target wasm regression_test.mbt
moon test --target wasm cli/arguments_wbtest.mbt
moon run scripts/smoke.mbtx
```

CI runs a focused P0/P1/P2 selection, both CLI smoke scripts and the browser build on Linux and Windows, without running the entire suite. [Testing details](TESTING.md) distinguish local evidence from CI evidence.

## Library integration and project materials

Add this module as a local path dependency until a Mooncakes version is published. Implement `AgentAdapter::respond`, return structured observations, and call `run` with a factory that creates a fresh adapter. [Independent adapter](examples/adapter/main.mbt) demonstrates retained session state and a custom scorer; [tested library walkthrough](README.mbt.md) uses the same public API.

- [Architecture](ARCHITECTURE.md), [scope](SCOPE.md), [implementation ledger](docs/IMPLEMENTATION.md)
- [Application brief](docs/APPLICATION.md), [demo script](docs/DEMO.md), [release preparation](docs/RELEASE.md)
- [Security](SECURITY.md), [contributing](CONTRIBUTING.md), [third-party notices](THIRD_PARTY_NOTICES.md)

Apache-2.0. No Mooncakes publication or paid-provider benchmark is claimed. Live protocol behavior is exercised with local HTTP contract servers.
