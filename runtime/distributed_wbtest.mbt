///|
test "remote merge rejects forged passing observations and duplicate results" {
  let source = "{\"id\":\"a\",\"input\":null,\"expected_output\":true}"
  let request : ShardRequest = {
    schema: 1,
    run_id: "r",
    shard_id: 0,
    dataset_jsonl: source,
    dataset_id: "d",
    dataset_version: "1",
    case_ids: ["a"],
    limits: @eval.Limits::default(),
    repeat: 1,
  }
  let dataset = shard_dataset(request)
  let o : @eval.Observation = {
    output: false,
    calls: [],
    state: null,
    elapsed_ms: 0,
    tokens: None,
  }
  let failed = @eval.run(dataset, _ => @eval.MockAgent::new([@eval.Reply(o)]))[0]
  let forged : ShardResponse = {
    schema: 1,
    run_id: "r",
    shard_id: 0,
    results: [{ ..failed, status: @eval.Passed, }],
  }
  assert_true(
    try {
      validate_shard(request, forged)
      false
    } catch {
      _ => true
    },
  )
  assert_true(
    try {
      validate_shard(request, { ..forged, results: [failed, failed], })
      false
    } catch {
      _ => true
    },
  )
}
