///|
/// Emit a public projection; plugin/judge free-form explanations stay private.
async fn p2_report(
  root : String,
  options : Map[String, String],
  dataset : @eval.Dataset,
  results : Array[@eval.CaseResult],
  wall_ms : Int32?,
  shards : Array[@runtime.ShardEvidence],
) -> Int32 {
  let mut failed = results
    .iter()
    .any(r => r.status != @eval.Passed && r.status != @eval.Skipped) ||
    shards.iter().any(s => !s.succeeded)
  let performance = @eval.analyze_performance(results, wall_ms?)
  let performance_checks : Array[@eval.Check] = match
    options.get("--performance-budget") {
    None => []
    Some(name) =>
      @eval.check_performance(
        performance,
        @json.from_json(load_json(root, name)),
      )
  }
  if performance_checks.iter().any(c => !c.passed) {
    failed = true
  }
  let registry = match options.get("--scorers") {
    None => @eval.ScoringRegistry::new()
    Some(name) => @eval.parse_scorers(read_bounded(root, name))
  }
  let scores : Array[@eval.ScoringResult] = []
  let safety : Array[Json] = []
  let policy : @eval.SafetyPolicy? = match options.get("--safety") {
    None => None
    Some(name) => Some(@json.from_json(load_json(root, name)))
  }
  for result in results {
    guard dataset.cases.iter().find_first(c => c.id == result.case_id)
      is Some(c) else {
      raise Usage("result has unknown case")
    }
    let score = registry.evaluate(c, result)
    if score.evidence.iter().any(e => e.error) {
      failed = true
    }
    scores.push({
      ..score,
      evidence: score.evidence.map(e => { ..e, reason: "[redacted]", }),
    })
    if policy is Some(policy) {
      let checks = @eval.check_safety(policy, result.observations)
      if checks.iter().any(c => !c.passed) {
        failed = true
      }
      safety.push({
        "case_id": Json::string(result.case_id),
        "repetition": @json.to_json(result.repetition),
        "checks": @json.to_json(checks),
      })
    }
  }
  let judges : Array[@runtime.JudgeEvidence] = []
  if options.get("--judge") is Some(name) {
    let agent = chat_config(load_json(root, name))
    let rubric : @runtime.Rubric = @json.from_json(
      load_json(root, need(options, "--rubric")),
    )
    let minimum : Double = @json.from_json(
      @json.parse(options.get("--judge-min-score").unwrap_or("0")),
    )
    if !(minimum >= 0.0 && minimum <= 1.0) {
      raise Usage("judge minimum must be 0..1")
    }
    for result in results {
      if result.status == @eval.Skipped {
        continue
      }
      guard dataset.cases.iter().find_first(c => c.id == result.case_id)
        is Some(c) else {
        raise Usage("unknown judge case")
      }
      let evidence = @runtime.judge(agent, rubric, c, result)
      if evidence.verdict.error || evidence.verdict.score < minimum {
        failed = true
      }
      judges.push({
        ..evidence,
        verdict: { ..evidence.verdict, reason: "[redacted]", },
      })
    }
  } else if options.contains("--rubric") ||
    options.contains("--judge-min-score") {
    raise Usage("rubric/threshold requires --judge")
  }
  let report : Json = {
    "schema": 2,
    "evaluation": @json.parse(@eval.json_report(results)),
    "performance": @json.to_json(performance),
    "performance_checks": @json.to_json(performance_checks),
    "scoring": @json.to_json(scores),
    "safety": Json::array(safety),
    "subjective_judges": @json.to_json(judges),
    "shards": @json.to_json(shards),
  }
  emit(root, options, report.stringify(indent=2))
  if failed {
    1
  } else {
    0
  }
}
