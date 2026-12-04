///|
fn render(
  results : Array[@eval.CaseResult],
  format : String,
) -> String raise Usage {
  match format {
    "json" => @eval.json_report(results)
    "markdown" => @eval.markdown_report(results)
    "junit" => @eval.junit_report(results)
    _ => raise Usage("format must be json, markdown or junit")
  }
}

///|
async fn execute(args : Array[String]) -> Int32 {
  let (command, options) = parse_args(args)
  let root = @fs.realpath(options.get("--root").unwrap_or("."))
  if ["live", "worker", "distributed", "team", "analyze", "attacks"].contains(
      command,
    ) {
    return execute_p2(command, options, root)
  }
  if command == "compare" {
    let old = @eval.decode_baseline(
      read_bounded(root, need(options, "--baseline"), budget=33554432),
    )
    let current = @eval.decode_baseline(
      read_bounded(root, need(options, "--current"), budget=33554432),
    )
    let diff = @eval.compare(old, current)
    emit(root, options, @json.to_json(diff).stringify(indent=2))
    return if diff.regressed.is_empty() &&
      diff.new_failures.is_empty() &&
      diff.removed.is_empty() {
      0
    } else {
      1
    }
  }
  if command == "report" {
    let b = @eval.decode_baseline(
      read_bounded(root, need(options, "--baseline"), budget=33554432),
    )
    emit(
      root,
      options,
      render(b.results, options.get("--format").unwrap_or("json")),
    )
    return 0
  }
  let dataset = @eval.parse_jsonl(
    read_bounded(root, need(options, "--dataset")),
    id=options.get("--dataset-id").unwrap_or("dataset"),
    version=options.get("--dataset-version").unwrap_or("1"),
  )
  if command == "validate" {
    println("valid: \{dataset.cases.length()} cases")
    return 0
  }
  let format = options.get("--format").unwrap_or("json")
  render([], format) |> ignore
  let recordings = @eval.parse_recordings(
    read_bounded(root, need(options, "--recordings")),
  )
  let repeat = @string.parse_int(options.get("--repeat").unwrap_or("1"))
  let limits : @eval.Limits = match options.get("--limits") {
    None => @eval.Limits::default()
    Some(name) => @json.from_json(@json.parse(read_bounded(root, name)))
  }
  let results = @eval.run(
    dataset,
    c => {
      guard recordings.get(c.id) is Some(steps) else {
        raise Usage("missing recording")
      }
      @eval.MockAgent::new(steps)
    },
    limits~,
    repeat~,
  )
  let current = @eval.baseline(dataset, results, limits~)
  let mut regression_failed = false
  if options.get("--baseline") is Some(name) {
    let diff = @eval.compare(
      @eval.decode_baseline(read_bounded(root, name, budget=33554432)),
      current,
    )
    regression_failed = !diff.regressed.is_empty() ||
      !diff.new_failures.is_empty() ||
      !diff.removed.is_empty()
    // Regression details are emitted in a separate compare command; stdout remains one report.
  }
  emit(root, options, render(results, format))
  if options.get("--save-baseline") is Some(name) {
    write_new(root, name, @eval.encode_baseline(current))
  }
  if regression_failed ||
    results
    .iter()
    .any(r => r.status != @eval.Passed && r.status != @eval.Skipped) {
    1
  } else {
    0
  }
}

///|
async fn main {
  let args = @env.args()[1:].to_owned()
  if args.is_empty() || args == ["--help"] {
    println(
      "MoonAgentEval: run|validate|compare|report|live|worker|distributed|team|analyze|attacks --root DIR [options]\nrun --dataset FILE --recordings FILE [--repeat N] [--format json|markdown|junit] [--output FILE]\nlive --dataset FILE --config FILE [--judge FILE --rubric FILE] [--scorers FILE] [--safety FILE]\nworker --recordings FILE|--config FILE [--listen 127.0.0.1:18743] --token-env ENV\ndistributed --dataset FILE --workers FILE [--run-id ID]\nteam --spec FILE --events FILE\nanalyze --baseline FILE [--wall-ms N] [--performance-budget FILE]\nattacks --seed N [--output FILE]\ncompare --baseline FILE --current FILE; report --baseline FILE [--format FORMAT]\nFiles are basenames inside --root; outputs must not exist. Exit: 0 pass, 1 evaluation/regression/policy failure, 2 usage/data/I/O error. See docs/P2-USAGE.md.",
    )
    @env.exit(if args.is_empty() { 2 } else { 0 })
  }
  let code = execute(args) catch {
    Usage(message) => {
      println("usage error: \{message}")
      2
    }
    @eval.Invalid(message) => {
      println("data error: \{message}")
      2
    }
    _ => {
      println(
        "operation failed: invalid input, incompatible baseline or filesystem error",
      )
      2
    }
  }
  @env.exit(code)
}
