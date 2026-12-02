# Offline demonstrations

Run from the repository root with the November 26 2026 or newer MoonBit toolchain:

```sh
moon run --target wasm cli -- validate --root examples/demo --dataset cases.jsonl
moon run --target wasm cli -- run --root examples/demo --dataset cases.jsonl --recordings recordings.json --repeat 3 --format markdown
moon run --target wasm cli -- run --root examples/demo --dataset cases.jsonl --recordings recordings.json --save-baseline local-good.json --output local-report.json
moon run --target wasm cli -- run --root examples/demo --dataset cases.jsonl --recordings regressed.json --save-baseline local-bad.json --format junit
moon run --target wasm cli -- compare --root examples/demo --baseline local-good.json --current local-bad.json
moon run --target wasm cli -- report --root examples/demo --baseline local-good.json --format junit
moon run --target wasm examples/adapter
```

The good recording passes all three cases. The regressed recording fails despite the weather final answer still being correct, loses multi-turn state, and times out on the JSON case. Its command and the comparison return exit 1. Baseline save/output names must be unused; choose fresh names on rerun. `local-*.json` files are ignored and contain private baseline values.

All observations and times in these fixtures are synthetic simulation data. This is not a live-model benchmark. The independent adapter example demonstrates real session state and a custom scorer using only MoonBit.
