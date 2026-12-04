# Third-party notices and provenance

MoonAgentEval source, examples, fixtures and documentation are original work produced with AI assistance, licensed Apache-2.0. No AgentEvals implementation is copied or vendored.

| Component | Use | License/source |
|---|---|---|
| MoonBit core | JSON, collections, UTF-8, env, buffer, async filesystem/process/HTTP/socket APIs | Apache-2.0, [moonbitlang/core](https://github.com/moonbitlang/core); distributed with toolchain |
| MoonBit toolchain | Compilation, Wasm runtime and scripting | External build tool; see [official distribution](https://www.moonbitlang.com/download/) for applicable terms |
| AgentEvals | Conceptual reference for trajectory match modes only | MIT upstream; [source](https://github.com/langchain-ai/agentevals) |
| actions/checkout | CI source checkout | MIT, [source](https://github.com/actions/checkout) |
| hustcer/setup-moonbit | CI toolchain installation | MIT, [source](https://github.com/hustcer/setup-moonbit) |

The module declares no third-party Mooncakes dependencies. The CLI uses the bundled core async APIs. Optional PDF authoring tools are development-only and do not ship as a runtime dependency. See [dataset licensing](DATASET_LICENSE.md) and [model usage](MODEL_USAGE.md).
