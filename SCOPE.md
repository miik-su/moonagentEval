# Scope

Evaluate agents rather than implement them. The library accepts structured observations through an adapter; the CLI replays recorded observations. No commands returned by an agent are executed.

P0: validated JSONL datasets, adapters, deterministic runner, assertions, tool matching, traces, fault simulation, metrics, JSON/Markdown reporting and CLI.

P1: multi-turn history, safety policies, resource limits, repeated runs, compatible baselines, custom scorers, JUnit and focused CI.

P2 (implemented in 0.2.0): async live models, independent judges, versioned scoring plugins, team trace evaluation, synthetic adversarial scenarios, performance gates, authenticated remote shards and a browser report explorer. See docs/P2-USAGE.md.

Outside this delivery: streaming provider SDK coverage, executing model-requested tools, durable distributed queues, executable plugin loading, encoded-secret DLP, a multi-agent orchestration framework and an untrusted-code sandbox.
