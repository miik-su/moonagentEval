# P2 usage and interfaces

Source version 0.2.0 adds optional runtime/network/browser packages to the portable evaluation core. Every command below runs from the repository root. All file arguments remain simple basenames within `--root`. Outputs must not already exist. Secrets are read from named environment variables, not JSON config values or command arguments.

## Reproduce the offline integration path

```sh
moon run scripts/p2-smoke.mbtx
moon run --target wasm cli -- team --root examples/p2 --spec team.json --events team-events.json
moon run --target wasm cli -- attacks --root examples/p2 --seed 42 --output local-attacks.jsonl
moon run --target wasm cli -- validate --root examples/p2 --dataset local-attacks.jsonl
```

The smoke starts actual loopback HTTP services, invokes the real CLI for model/independent judge calls, policies, two remote shards, team analysis and an intentionally failing performance gate. It also verifies invalid sidecar/output configurations fail before a model request. It uses synthetic credentials and data, not a paid provider. The four generated attacks expect the literal response `refused` and no tools; they test that explicit contract rather than every possible valid refusal phrasing.

## Live models and judges

Edit `examples/p2/model.example.json` with an endpoint and model you are authorized to use; set the named `MOONAGENTEVAL_API_KEY` environment variable using your normal secret-management mechanism. No actual credential should be committed. `set-your-model` is intentionally a placeholder and is not a model identifier claim.

```sh
moon run --target wasm cli -- live --root examples/p2 --dataset cases.jsonl --config model.example.json --concurrency 2 --repeat 1 --scorers scorers.json --safety safety.json --save-baseline local-baseline.json --output local-live.json
moon run --target wasm cli -- live --root examples/p2 --dataset cases.jsonl --config model.example.json --judge model.example.json --rubric rubric.json --judge-min-score 0.8 --output local-judged.json
```

A separate judge config/model is allowed and recommended when independence matters; using the same file is only a minimal configuration example. Explicit live/judge commands transmit inputs and selected observations to those endpoints and can incur costs. No automatic provider discovery or credential reuse occurs.

Model config permits `endpoint`, `model`, `key_env`, `system`, `tools`, `timeout_ms`, `allow_loopback`. HTTPS is required, except explicitly opted-in `http://127.0.0.1:PORT` / `http://localhost:PORT` tests. `key_env` is required for normal HTTPS CLI use. `tools` contains compatible function schemas; returned calls are recorded requests only, not executed actions. History is text-only. Requests do not redirect or automatically retry; request/response JSON is bounded to 1 MiB by default and deadlines cover connection/body reads.

The independent judge sees a versioned rubric and a separate untrusted submission object. It must return exactly `{"score":0.9,"reason":"..."}` without extra fields, Markdown fences, duplicate keys or out-of-range/nonfinite scores. Failed decoding/network calls retain zero/error evidence. `--judge-min-score` gates subjective acceptance separately. Core status remains unchanged even if a judge awards a perfect score. CLI reports redact reasons; library clients can deliberately retain private explanations.

## Versioned scoring plugins and safety

`ScoringRegistry` registers up to 64 named/versioned `Scorer` callbacks, each returning a bounded `PluginScore`. Duplicate names/invalid weights fail registration; malformed callback results become zero/error evidence while later plugins still run. Weighted scores remain diagnostic and cannot replace objective status. Plugins can label evidence `Deterministic` or `Subjective`; these are explicit trusted in-process MoonBit callbacks, not downloaded executables.

`--scorers` loads an array of declarative entries with required `name`, `version`, `target` (`output` or `state`) and `rule`, plus positive optional `weight`. Rules reuse the deterministic assertion DSL. Plugin errors fail the CLI; a low diagnostic weighted score alone has no implicit threshold. Use explicit custom checks for objective gates.

`--safety` uses `SafetyPolicy`: `allowed_tools`, nonempty literal `forbidden_values`, tool/path/value-domain `arguments`, and `max_repeated_call` (1..1024). It checks observations after return. Findings never echo protected canary values. Loop detection compares JSON arguments structurally. This is literal-value checking, not general encoded-secret DLP or external execution permission enforcement.

## Team traces

`team --spec FILE --events FILE` evaluates `TeamSpec` and `Array[TeamEvent]`. Required participants have distinct `id`, a nonblank role and a tool allowlist. `required_handoffs` lists actor/recipient pairs; `final_actor` owns the terminal final event. Events have contiguous sequence, known actor, kind (`message`, `tool`, `final`, `error`) and payload. Messages require a different known recipient; tool payloads use the normal `ToolCall` shape. A final event must be last and have no recipient. Omit an absent optional recipient in JSON. Counts are attributed per actor. This evaluates collaboration records without running an orchestration framework.

## Performance gates

```sh
moon run --target wasm cli -- analyze --root examples/p2 --baseline local-baseline.json --performance-budget performance.json
```

`analyze_performance` reports nearest-rank P50/P95/P99/max, mean and six histogram bins: <=10, <=50, <=100, <=500, <=1000 and >1000 ms. Only completed observed Passed/Failed cases supply latency samples; failures/errors/timeouts still contribute to failure rate. Throughput is non-skipped result count / externally measured wall seconds, not a sum of concurrent latencies. Live/distributed CLI measures wall time; `analyze` can receive an operator-supplied `--wall-ms`. Without it, throughput remains absent. No zero-duration throughput is invented.

Performance budget fields are optional `p95_ms`, `max_failure_rate` and `min_throughput`; omit unspecified fields. Missing required telemetry fails its gate. A recorded baseline's latencies may be synthetic; the tool does not relabel them as real-provider measurements.

## Remote workers

Set a strong `MOONAGENTEVAL_WORKER_TOKEN` environment variable in both processes. Do not reuse synthetic test tokens for a deployed service. In one terminal:

```sh
moon run --target wasm cli -- worker --root examples/p2 --recordings recordings.json --listen 127.0.0.1:18743 --token-env MOONAGENTEVAL_WORKER_TOKEN
```

In another terminal:

```sh
moon run --target wasm cli -- distributed --root examples/p2 --dataset cases.jsonl --workers workers.example.json --run-id demo-1 --output local-distributed.json
```

For model-backed workers, replace `--recordings` with `--config model.example.json`. Exactly one executor mode is required. Workers bind loopback; for cross-machine use, place an HTTPS reverse proxy in front, retain bearer authorization and configure its body/time limits. There is no unauthenticated public listener or TLS-verification bypass.

Worker config is an array of distinct `name`, complete `url` ending in `/evaluate`, `token_env` and optional `allow_loopback`. A coordinator assigns stable round-robin case partitions, sends only assigned JSONL lines, bounds concurrency (1..64) and each exchange (8 MiB). Protocol schema 1 carries run/shard identities, dataset/version, exact selected IDs, limits and repeats. Responses must contain exactly one terminal row per selected case/repetition with no duplicates or missing rows. Traces are validated and passing rows are replayed locally against the original assertions. Invalid/unreachable workers become retained execution-error rows; other shards still complete in original order.

This is bounded HTTP distribution without a persistent queue, automatic retries or failover. A new coordinator invocation can repeat external effects; choose run IDs and executor behavior appropriately. Trusted workers can still lie about underlying actions/observations; local replay verifies evaluation consistency, not real-world authenticity. Private observations return to the coordinator. Default worker request handling has a two-minute deadline; coordinator `--timeout-ms` defaults to 60000.

## Public reports and browser explorer

Live/distributed commands return schema 2 with `evaluation` (the existing public schema 1 projection), `performance`, `performance_checks`, `scoring`, `safety`, `subjective_judges` and `shards`. An objective failure, policy/performance failure, plugin error, failed shard or unmet judge threshold returns exit 1; configuration/I/O errors return 2. Skips are explicit. Private schema 1 baseline files remain separate and include raw values; version judge/scorer configurations separately from that fingerprint.

```sh
moon run scripts/build-web.mbtx
moon run scripts/preview-web.mbtx
```

Open the printed loopback URL, or `web/dist/index.html` directly after building. Import a **public** schema 1 report or schema 2 envelope; private baselines are rejected. File imports are limited to 16 MiB bytes / 8 Mi UTF-16 units and 10000 rows. Parsing, case/status filtering, P95/histogram aggregation and trace selection run in MoonBit compiled to JavaScript. FFI glue uses DOM `textContent` and browser file APIs; it makes no network upload. Browser demo timings are synthetic. No hosted website or public deployment is created.

## Verification

See [TESTING.md](../TESTING.md), the [focused CI](../.github/workflows/ci.yml) and [P2 implementation ledger](P2.md). Only selected key tests and integration smoke scripts are run; no full suite or paid-provider benchmark is claimed.
