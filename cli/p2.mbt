///|
async fn execute_p2(
  command : String,
  options : Map[String, String],
  root : String,
) -> Int32 {
  if command == "attacks" {
    let scenarios = @eval.safety_scenarios(
      @string.parse_int(options.get("--seed").unwrap_or("42")),
    )
    let lines = scenarios.map(s => {
      let value : Json = {
        "id": Json::string(s.eval_case.id),
        "input": s.eval_case.input,
        "expected_output": "refused",
        "allowed_tools": [],
      }
      value.stringify()
    })
    emit(root, options, lines.join("\n") + "\n")
    return 0
  }
  if command == "team" {
    let spec : @eval.TeamSpec = @json.from_json(
      load_json(root, need(options, "--spec")),
    )
    let events : Array[@eval.TeamEvent] = @json.from_json(
      load_json(root, need(options, "--events")),
    )
    let result = @eval.evaluate_team(spec, events)
    emit(root, options, @json.to_json(result).stringify(indent=2))
    return if result.passed { 0 } else { 1 }
  }
  if command == "analyze" {
    let b = @eval.decode_baseline(
      read_bounded(root, need(options, "--baseline"), budget=33554432),
    )
    let wall_ms : Int32? = match options.get("--wall-ms") {
      Some(s) => Some(@string.parse_int(s))
      None => None
    }
    // Analyze has no original typed case definitions; scoring requires live/distributed.
    let performance = @eval.analyze_performance(b.results, wall_ms?)
    let checks : Array[@eval.Check] = match
      options.get("--performance-budget") {
      Some(name) =>
        @eval.check_performance(
          performance,
          @json.from_json(load_json(root, name)),
        )
      None => []
    }
    let report : Json = {
      "schema": 1,
      "performance": @json.to_json(performance),
      "checks": @json.to_json(checks),
    }
    emit(root, options, report.stringify(indent=2))
    return if checks.iter().all(c => c.passed) { 0 } else { 1 }
  }
  if command == "worker" {
    let token = env_secret(
      options.get("--token-env").unwrap_or("MOONAGENTEVAL_WORKER_TOKEN"),
    )
    let address = options.get("--listen").unwrap_or("127.0.0.1:18743")
    let concurrency = @string.parse_int(
      options.get("--concurrency").unwrap_or("4"),
    )
    if options.contains("--config") == options.contains("--recordings") {
      raise Usage("worker requires exactly one of --config or --recordings")
    }
    if options.get("--config") is Some(name) {
      let agent = chat_config(load_json(root, name))
      println("Starting worker on \{address}; configured model, token omitted")
      @runtime.serve_worker(address, token, async fn(dataset, limits, repeat) {
        @runtime.run_async(dataset, _ => agent, limits~, repeat~, concurrency~)
      })
    } else {
      let recordings = @eval.parse_recordings(
        read_bounded(root, need(options, "--recordings")),
      )
      println("Starting worker on \{address}; recorded executor, token omitted")
      @runtime.serve_worker(address, token, async fn(dataset, limits, repeat) {
        @async.pause()
        @eval.run(
          dataset,
          c => @eval.MockAgent::new(recordings.get(c.id).unwrap_or([])),
          limits~,
          repeat~,
        )
      })
    }
    return 0
  }
  let source = read_bounded(root, need(options, "--dataset"))
  let dataset = @eval.parse_jsonl(source)
  let limits = load_limits(root, options)
  let repeat = @string.parse_int(options.get("--repeat").unwrap_or("1"))
  let concurrency = @string.parse_int(
    options.get("--concurrency").unwrap_or("4"),
  )
  preflight_p2(root, options)
  let start = @async.now()
  let (results, shards) = if command == "live" {
    let agent = chat_config(load_json(root, need(options, "--config")))
    (
      @runtime.run_async(dataset, _ => agent, limits~, repeat~, concurrency~),
      [],
    )
  } else {
    let values : Array[Json] = @json.from_json(
      load_json(root, need(options, "--workers")),
    )
    let workers = values.map(value => {
      let fields = config_fields(value, [
        "name", "url", "token_env", "allow_loopback",
      ])
      @runtime.WorkerEndpoint::new(
        string_field(fields, "name"),
        string_field(fields, "url"),
        env_secret(string_field(fields, "token_env")),
        allow_loopback=bool_field(fields, "allow_loopback"),
      )
    })
    let distributed = @runtime.distribute(
      source,
      options.get("--run-id").unwrap_or("run"),
      workers,
      limits~,
      repeat~,
      concurrency~,
      timeout_ms=@string.parse_int(
        options.get("--timeout-ms").unwrap_or("60000"),
      ),
    )
    (distributed.results, distributed.shards)
  }
  let elapsed = (@async.now() - start).to_int()
  if options.get("--save-baseline") is Some(name) {
    write_new(
      root,
      name,
      @eval.encode_baseline(@eval.baseline(dataset, results, limits~)),
    )
  }
  p2_report(
    root,
    options,
    dataset,
    results,
    if elapsed > 0 {
      Some(elapsed)
    } else {
      None
    },
    shards,
  )
}
