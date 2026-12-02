///|
test "metrics exact denominators absent telemetry and repeat consistency" {
  let empty = @moonagent_eval.summarize([])
  assert_eq(empty.success.value, None)
  assert_eq(empty.average_latency_ms, None)
  let c = @moonagent_eval.EvalCase::new("x", "hi", "ok")
  let d : @moonagent_eval.Dataset = {
    id: "d",
    version: "1",
    cases: [c, { ..c, id: "skip", skip: true, }],
  }
  let reply : @moonagent_eval.Observation = {
    output: "ok",
    calls: [],
    state: null,
    elapsed_ms: 10,
    tokens: None,
  }
  let r = @moonagent_eval.run(
    d,
    _ => @moonagent_eval.MockAgent::new([@moonagent_eval.Reply(reply)]),
    repeat=3,
  )
  let m = @moonagent_eval.summarize(r)
  assert_eq(m.success.value, Some(0.5))
  assert_eq(m.consistency.correct, 2)
  assert_eq(m.consistency.total, 2)
  assert_eq(m.tool_accuracy.total, 0)
  assert_eq(m.p95_latency_ms, Some(10))
  assert_eq(m.tokens, None)
}
