# Live model transport

`runtime.ChatAgent` implements the async adapter for OpenAI-compatible Chat Completions endpoints. Supply the complete HTTPS URL, explicit model and a key read from an environment variable. Configuration is neither JSON-serializable nor debug-printable; requests have no credentials in their body. The HTTP path does not redirect/retry, bounds both request/response bytes and applies one cancellable deadline. Cleartext requires an explicit loopback-only test opt-in.

`run_async` creates independent sessions, uses real monotonic elapsed time, limits concurrent cases and preserves original result order. It scores collected observations with the existing deterministic runner. The async deadline can cancel cooperative network waits, but is not a CPU/process sandbox.

The model transport records function-call **requests**, with `result: null`, and marks state `tool_calls_are_requests: true`. It does not execute tools. A valid request is not evidence that a real external tool was executed successfully. Use a full Agent adapter with execution traces for that claim. Text-only multi-turn history is supported; continuing a tool execution conversation is the responsibility of a full Agent adapter.

`runtime/chat_test.mbt` uses a real local MoonBit HTTP server to verify authorization, message history, response decoding and tool argument parsing. No paid API request is made. A provider-backed run requires the operator's endpoint/model/key and is not implied by contract tests.

Protocol source: [Chat Completions API](https://developers.openai.com/api/reference/resources/chat), reviewed 2026-12-03. Network APIs were verified against installed `moonbitlang/core/async/http/pkg.generated.mbti`; no third-party HTTP SDK is used.
