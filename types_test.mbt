///|
test "core identity budgets and state transitions" {
  let c = @moonagent_eval.EvalCase::new("one", "input", true)
  assert_eq(c.rules.length(), 1)
  @moonagent_eval.Limits::default().validate()
  assert_true(@moonagent_eval.Pending.can_transition(@moonagent_eval.Running))
  assert_false(@moonagent_eval.Passed.can_transition(@moonagent_eval.Running))
  assert_true(
    (Some(@moonagent_eval.EvalCase::new(" ", "", "")) catch { _ => None })
    is None,
  )
  let invalid = { ..@moonagent_eval.Limits::default(), max_steps: 0, }
  assert_true(
    try {
      invalid.validate()
      false
    } catch {
      _ => true
    },
  )
}
