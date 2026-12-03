///|
test "diagnostic score bounds and terminal error treatment" {
  let c = @moonagent_eval.EvalCase::new("score", null, true)
  let d : @moonagent_eval.Dataset = { id: "d", version: "1", cases: [c], }
  let reply : @moonagent_eval.Observation = {
    output: true,
    calls: [],
    state: null,
    elapsed_ms: 0,
    tokens: None,
  }
  let good = @moonagent_eval.run(d, _ => {
      @moonagent_eval.MockAgent::new([@moonagent_eval.Reply(reply)])
    })[0]
  assert_eq(good.score(), Some(1.0))
  assert_eq({ ..good, status: @moonagent_eval.Timeout, }.score(), Some(0.0))
  assert_eq({ ..good, status: @moonagent_eval.Skipped, }.score(), None)
  let bad = @moonagent_eval.run(d, _ => {
      @moonagent_eval.MockAgent::new([
        @moonagent_eval.Reply({ ..reply, output: false, }),
      ])
    })[0]
  guard bad.score() is Some(score) else { fail("missing failure score") }
  assert_true(score >= 0.0 && score < 1.0)
}
