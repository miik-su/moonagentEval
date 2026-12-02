///|
test "dataset physical line diagnostics and strict validation" {
  let source = "\n{\"id\":\"one\",\"input\":\"hi\",\"expected_output\":true}\r\n"
  let d = @moonagent_eval.parse_jsonl(source)
  assert_eq(d.cases.length(), 1)
  assert_eq(d, @moonagent_eval.parse_jsonl(source))
  for
    bad in [
      "",
      "{}",
      source + source,
      "{\"id\":\"x\",\"id\":\"y\"}",
      "{\"id\":\"x\",\"input\":0,\"expected_output\":0,\"typo\":1}",
    ] {
    assert_true(
      try {
        @moonagent_eval.parse_jsonl(bad) |> ignore
        false
      } catch {
        _ => true
      },
    )
  }
  let error = try {
    @moonagent_eval.parse_jsonl("\n{") |> ignore
    ""
  } catch {
    @moonagent_eval.Invalid(message) => message
    _ => "unexpected error"
  }
  assert_true(error.contains("line 2"))
}
