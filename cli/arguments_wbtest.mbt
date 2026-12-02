///|
test "CLI rejects traversal duplicate and unknown options" {
  for name in ["../x", "C:evil", "a/b", "a\\b", ".", "..", "x\u0000y"] {
    assert_true(
      try {
        safe_name(name)
        false
      } catch {
        _ => true
      },
    )
  }
  safe_name("cases.jsonl")
  for
    args in [
      ["run", "--repeat", "1", "--repeat", "2"],
      ["run", "--unknown", "x"],
      ["run", "--dataset"],
    ] {
    assert_true(
      try {
        parse_args(args) |> ignore
        false
      } catch {
        _ => true
      },
    )
  }
}
