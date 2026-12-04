# Async model transport and independent judge contracts

See [P2 usage](../docs/P2-USAGE.md) for actual endpoint/key configuration and CLI workflows. `run_async` accepts an `AsyncAgent` factory and returns core results in input order with measured timing and bounded I/O cancellation. It does not execute model-requested tools.

The following walkthrough checks the protocol without making a network request:

```mbt check
///|
test "model and judge contract walkthrough" {
  let agent = @runtime.ChatAgent::new(
    "https://example.invalid/v1/chat/completions", "configured-model",
  )
  let request = agent.request("hello", [])
  assert_true(
    request is { "model": String("configured-model"), "stream": False, .. },
  )
  let verdict = @runtime.decode_verdict(
    "{\"score\":0.8,\"reason\":\"clear response\"}",
  )
  assert_eq(verdict.score, 0.8)
}
```

Library judge evidence retains its private explanation and rubric/model identifiers. CLI public envelopes redact free-form explanations and never overwrite deterministic result statuses. Worker endpoints require explicit bearer credentials; only assigned case lines are transmitted, and locally replayed passes verify evaluation consistency rather than real-world action authenticity.
