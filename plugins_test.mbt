///|
test "plugin weighting isolates malformed scores and preserves deterministic failure" {
  let c = @moonagent_eval.EvalCase::new("x", null, true)
  let d : @moonagent_eval.Dataset = { id: "d", version: "1", cases: [c], }
  let result = @moonagent_eval.run(d, _ => {
      @moonagent_eval.MockAgent::new([@moonagent_eval.Fail("x")])
    })[0]
  let registry = @moonagent_eval.ScoringRegistry::new()
  registry.register(
    @moonagent_eval.Scorer::new(
      "subjective",
      "1",
      (_, _) => { score: 1.0, reason: "perfect", },
      kind=@moonagent_eval.Subjective,
      weight=3.0,
    ),
  )
  registry.register(
    @moonagent_eval.Scorer::new("bad", "1", (_, _) => {
      score: 2.0,
      reason: "invalid",
    }),
  )
  let score = registry.evaluate(c, result)
  assert_eq(score.weighted_score, Some(0.75))
  assert_false(score.objective_passed)
  assert_true(score.evidence[1].error)
  assert_true(
    try {
      registry.register(
        @moonagent_eval.Scorer::new("bad", "2", (_, _) => {
          score: 0.0,
          reason: "",
        }),
      )
      false
    } catch {
      _ => true
    },
  )
}
