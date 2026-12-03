# Contributing

Use current MoonBit and keep evaluation logic in MoonBit. Add behavior to the focused source file in the public package; put host I/O in `cli`. Preserve public concrete type ownership and review `pkg.generated.mbti` after `moon info --target wasm`.

For a change, provide a minimal reproduction or example, run `moon check --target wasm` and the relevant named test, then `moon fmt` and `moon info --target wasm`. Do not run a full suite for this delivery. Use `.mbtx` for project automation; `scripts/smoke.mbtx` launches argument arrays without a shell. Update docs and fixtures when formats change.

Each commit should implement a coherent change with a clear `feat`, `fix`, `test`, `docs` or `ci` message. Do not fabricate development dates, empty commits, benchmark results or code size. Open a PR with concrete behavior and validation evidence. Contributions are licensed under Apache-2.0; disclose copied third-party material and its license.

AI assistance was used to develop this initial implementation, tests and documentation. Treat generated code as reviewable engineering work; tests and source are the evidence of behavior.
