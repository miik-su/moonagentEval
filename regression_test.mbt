///|
test "regression roundtrip detects changed behavior rejects changed definitions" {
  let c = @moonagent_eval.EvalCase::new("x", "hi", "ok")
  let d : @moonagent_eval.Dataset = { id: "d", version: "1", cases: [c], }
  let reply : @moonagent_eval.Observation = {
    output: "ok",
    calls: [],
    state: null,
    elapsed_ms: 1,
    tokens: None,
  }
  let before = @moonagent_eval.baseline(
    d,
    @moonagent_eval.run(d, _ => {
      @moonagent_eval.MockAgent::new([@moonagent_eval.Reply(reply)])
    }),
  )
  let after = @moonagent_eval.baseline(
    d,
    @moonagent_eval.run(d, _ => {
      @moonagent_eval.MockAgent::new([
        @moonagent_eval.Reply({ ..reply, output: "wrong", }),
      ])
    }),
  )
  let decoded = @moonagent_eval.decode_baseline(
    @moonagent_eval.encode_baseline(before),
  )
  assert_eq(decoded, before)
  assert_eq(@moonagent_eval.compare(decoded, after).regressed.length(), 1)
  assert_eq(@moonagent_eval.compare(after, before).recovered.length(), 1)
  assert_true(
    try {
      @moonagent_eval.compare(before, { ..after, dataset_version: "2", })
      |> ignore
      false
    } catch {
      _ => true
    },
  )
  assert_true(
    try {
      @moonagent_eval.compare(before, { ..after, definition: null, }) |> ignore
      false
    } catch {
      _ => true
    },
  )
}
