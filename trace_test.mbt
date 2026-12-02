///|
test "trace lifecycle serialization and free text redaction" {
  let events : Array[@moonagent_eval.TraceEvent] = [
    { sequence: 0, time_ms: 0, kind: "start", payload: null, },
    {
      sequence: 1,
      time_ms: 1,
      kind: "input",
      payload: { "api_key": "secret-123" },
    },
    { sequence: 2, time_ms: 2, kind: "output", payload: "password=secret-123", },
    { sequence: 3, time_ms: 2, kind: "end", payload: null, },
  ]
  let encoded = @moonagent_eval.encode_trace(events)
  assert_false(encoded.contains("secret-123"))
  assert_eq(
    @moonagent_eval.encode_trace(@moonagent_eval.decode_trace(encoded)),
    encoded,
  )
  let invalid = [{ ..events[0], time_ms: 3, }, events[3]]
  assert_true(
    try {
      @moonagent_eval.validate_trace(invalid)
      false
    } catch {
      _ => true
    },
  )
}
