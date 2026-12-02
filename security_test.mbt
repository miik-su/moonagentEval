///|
test "security rejects depth inversion extra arguments and oversized budgets" {
  let mut rule = @moonagent_eval.Equals(true)
  for _ in 0..<17 {
    rule = @moonagent_eval.Not(rule)
  }
  assert_false(rule.evaluate(false))
  let e : @moonagent_eval.ExpectedCall = {
    name: "x",
    arguments: { "a": 1 },
    optional: false,
  }
  let a : @moonagent_eval.ToolCall = {
    name: "x",
    arguments: { "a": 1, "injected": true },
    result: null,
    failed: false,
  }
  assert_true(
    @moonagent_eval.check_tools([e], [a], @moonagent_eval.Unordered)
    .iter()
    .any(c => !c.passed),
  )
  let invalid = { ..@moonagent_eval.Limits::default(), max_steps: 2147483647, }
  assert_true(
    try {
      invalid.validate()
      false
    } catch {
      _ => true
    },
  )
}

///|
test "security enforces cumulative output and timeout accounting" {
  let c = @moonagent_eval.EvalCase::new("x", null, true)
  let d : @moonagent_eval.Dataset = {
    id: "d",
    version: "1",
    cases: [{ ..c, turns: [null], }],
  }
  let reply : @moonagent_eval.Observation = {
    output: true,
    calls: [],
    state: null,
    elapsed_ms: 1,
    tokens: None,
  }
  let limits = { ..@moonagent_eval.Limits::default(), max_output: 100, }
  let script = [@moonagent_eval.Reply(reply), @moonagent_eval.Reply(reply)]
  assert_eq(
    @moonagent_eval.run(d, _ => @moonagent_eval.MockAgent::new(script), limits~)[0].status,
    @moonagent_eval.Failed,
  )
  let timed = @moonagent_eval.run(
    d,
    _ => @moonagent_eval.MockAgent::new(script),
    limits={ ..limits, max_output: 1000, timeout_ms: 1, },
  )
  assert_eq(timed[0].status, @moonagent_eval.Timeout)
}
