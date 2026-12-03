///|
test "performance quantiles buckets real wall throughput and missing data gates" {
  let c = @moonagent_eval.EvalCase::new("x", null, true)
  let d : @moonagent_eval.Dataset = { id: "d", version: "1", cases: [c], }
  let observation : @moonagent_eval.Observation = {
    output: true,
    calls: [],
    state: null,
    elapsed_ms: 10,
    tokens: None,
  }
  let result = @moonagent_eval.run(d, _ => {
      @moonagent_eval.MockAgent::new([@moonagent_eval.Reply(observation)])
    })[0]
  let report = @moonagent_eval.analyze_performance(
    [result, { ..result, elapsed_ms: 200, }],
    wall_ms=1000,
  )
  assert_eq(report.p50_ms, Some(10))
  assert_eq(report.p95_ms, Some(200))
  assert_eq(report.throughput_per_second, Some(2.0))
  assert_eq(report.histogram, [1, 0, 0, 1, 0, 0])
  let empty = @moonagent_eval.analyze_performance([])
  let budget : @moonagent_eval.PerformanceBudget = {
    p95_ms: Some(100),
    max_failure_rate: None,
    min_throughput: Some(1.0),
  }
  assert_true(
    @moonagent_eval.check_performance(empty, budget).iter().all(c => !c.passed),
  )
}
