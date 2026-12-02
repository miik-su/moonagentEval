# Scope

Evaluate agents rather than implement them. The library accepts structured observations through an adapter; the CLI replays recorded observations. No commands returned by an agent are executed.

P0: validated JSONL datasets, adapters, deterministic runner, assertions, tool matching, traces, fault simulation, metrics, JSON/Markdown reporting and CLI.

P1: multi-turn history, safety policies, resource limits, repeated runs, compatible baselines, custom scorers, JUnit and focused CI.

P2 (future): live model adapters, subjective judges, distributed evaluation and a web UI.
