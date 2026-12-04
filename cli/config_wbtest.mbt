///|
test "live configuration rejects embedded keys unknown fields and missing credentials" {
  let invalid_configs : Array[Json] = [
    {
      "endpoint": "https://example.invalid/chat",
      "model": "fixture",
      "key": "must-not-be-a-config-field",
    },
    { "endpoint": "https://example.invalid/chat", "model": "fixture" },
    {
      "endpoint": "http://example.invalid/chat",
      "model": "fixture",
      "allow_loopback": true,
    },
  ]
  for invalid in invalid_configs {
    assert_true(
      try {
        chat_config(invalid) |> ignore
        false
      } catch {
        _ => true
      },
    )
  }
  chat_config({
    "endpoint": "http://127.0.0.1:12345/chat",
    "model": "fixture",
    "allow_loopback": true,
  })
  |> ignore
}
