# Known limitations

- Serial deterministic evaluator; no parallel/distributed scheduling, live model SDK, subjective scoring, multi-agent evaluation, web UI or OS sandbox.
- An adapter runs synchronously. A blocked/malicious adapter cannot be preempted by the library. Live I/O deadlines and resource cleanup belong to the adapter. The library enforces returned elapsed-time budgets and explicit timeout errors.
- Tool whitelist checks validate observations after return; they cannot undo a tool action performed externally. Use an external sandbox/permission boundary when executing untrusted agents.
- Input budgets apply to serialized JSON units; filesystem limits apply to bytes. These are different documented limits. Large programmatically constructed JSON or an adapter allocating memory is outside the evaluator's process-isolation guarantees.
- Default reports redact string payload values and omit detailed check messages. Identifiers, JSON keys, custom category names, and numeric values remain visible. Do not use secrets as IDs/keys/categories. In-memory results and private baselines retain sensitive values.
- Baselines are strict, unencrypted private artifacts. They have no cryptographic authenticity guarantee; load only trusted baselines. Dataset changes require a new baseline. Custom scorer implementation/version is not fingerprinted.
- Assertion field paths navigate objects only. Multi-turn assertions inspect final output/state; tool checks aggregate all turns. No per-turn assertion DSL, model judge, recovery-rate or safety attack taxonomy is claimed.
- Telemetry is adapter-supplied, unverified and optional. CLI fixture timings are synthetic. No real-model benchmark, full-suite run, fuzzing campaign or coverage percentage is claimed.
- CLI outputs use exclusive creation; a failure can leave a partial new file. The root directory must be trusted against concurrent renames/symlink changes. Filesystem checks are not a hostile concurrent filesystem sandbox.
- Mooncakes publication and tagged releases have not been performed. This repository contains publication-ready metadata and source, not a claim of registry availability.
