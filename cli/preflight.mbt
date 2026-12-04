///|
/// Validate sidecar configuration and file destinations before any paid/model/remote call.
async fn preflight_p2(root : String, options : Map[String, String]) -> Unit {
  for key in ["--output", "--save-baseline"] {
    if options.get(key) is Some(name) {
      safe_name(name)
      if @fs.exists(root + "/" + name) {
        raise Usage("output already exists")
      }
    }
  }
  if options.get("--output") is Some(output) &&
    options.get("--save-baseline") == Some(output) {
    raise Usage("report and private baseline need different file names")
  }
  if options.get("--scorers") is Some(name) {
    @eval.parse_scorers(read_bounded(root, name)) |> ignore
  }
  if options.get("--safety") is Some(name) {
    let policy : @eval.SafetyPolicy = @json.from_json(load_json(root, name))
    @eval.check_safety(policy, []) |> ignore
  }
  if options.get("--performance-budget") is Some(name) {
    let budget : @eval.PerformanceBudget = @json.from_json(
      load_json(root, name),
    )
    @eval.check_performance(@eval.analyze_performance([]), budget) |> ignore
  }
  if options.get("--judge") is Some(name) {
    chat_config(load_json(root, name)) |> ignore
    let rubric : @runtime.Rubric = @json.from_json(
      load_json(root, need(options, "--rubric")),
    )
    if rubric.id.trim().is_empty() ||
      rubric.version.trim().is_empty() ||
      rubric.criteria.trim().is_empty() ||
      rubric.criteria.length() > 16384 {
      raise Usage("invalid rubric")
    }
    let minimum : Double = @json.from_json(
      @json.parse(options.get("--judge-min-score").unwrap_or("0")),
    )
    if !(minimum >= 0.0 && minimum <= 1.0) {
      raise Usage("invalid judge threshold")
    }
  } else if options.contains("--rubric") ||
    options.contains("--judge-min-score") {
    raise Usage("rubric/threshold requires --judge")
  }
}
