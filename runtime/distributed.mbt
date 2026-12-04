///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct ShardRequest {
  schema : Int32
  run_id : String
  shard_id : Int32
  dataset_jsonl : String
  dataset_id : String
  dataset_version : String
  case_ids : Array[String]
  limits : @eval.Limits
  repeat : Int32
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct ShardResponse {
  schema : Int32
  run_id : String
  shard_id : Int32
  results : Array[@eval.CaseResult]
}

///|
/// Credentials deliberately have no serialization/debug implementation.
pub struct WorkerEndpoint {
  name : String
  url : String
  token : String
  loopback : Bool
}

///|
pub fn WorkerEndpoint::new(
  name : String,
  url : String,
  token : String,
  allow_loopback~ : Bool = false,
) -> WorkerEndpoint raise @eval.EvalError {
  validate_endpoint(url, allow_loopback~)
  if name.trim().is_empty() ||
    token.length() < 16 ||
    token.length() > 512 ||
    token.contains("\r") ||
    token.contains("\n") {
    raise @eval.Invalid("worker requires a name and 16..512 character token")
  }
  { name, url, token, loopback: allow_loopback, }
}

///|
pub fn shard_dataset(request : ShardRequest) -> @eval.Dataset raise {
  if request.schema != 1 ||
    request.run_id.trim().is_empty() ||
    request.run_id.length() > 128 ||
    request.shard_id < 0 ||
    request.case_ids.is_empty() ||
    request.case_ids.length() > 10000 ||
    request.repeat < 1 ||
    request.repeat > 100 ||
    request.case_ids.length() * request.repeat > 10000 {
    raise @eval.Invalid("invalid shard protocol or limits")
  }
  request.limits.validate()
  let dataset = @eval.parse_jsonl(
    request.dataset_jsonl,
    id=request.dataset_id,
    version=request.dataset_version,
  )
  let selected : Map[String, Bool] = Map([])
  for id in request.case_ids {
    if selected.contains(id) || !dataset.cases.iter().any(c => c.id == id) {
      raise @eval.Invalid("unknown/duplicate shard case id")
    }
    selected[id] = true
  }
  { ..dataset, cases: dataset.cases.filter(c => selected.contains(c.id)), }
}

///|
fn result_key(id : String, repetition : Int32) -> String {
  @json.to_json((id, repetition)).stringify()
}

///|
/// Passing claims are replayed locally; malformed/missing/duplicate rows fail the shard.
fn validate_shard(
  request : ShardRequest,
  response : ShardResponse,
) -> Unit raise {
  if response.schema != 1 ||
    response.run_id != request.run_id ||
    response.shard_id != request.shard_id {
    raise @eval.Invalid("shard identity mismatch")
  }
  let dataset = shard_dataset(request)
  if response.results.length() != dataset.cases.length() * request.repeat {
    raise @eval.Invalid("missing or extra shard results")
  }
  let seen : Map[String, Bool] = Map([])
  for result in response.results {
    let k = result_key(result.case_id, result.repetition)
    guard dataset.cases.iter().find_first(c => c.id == result.case_id)
      is Some(c) else {
      raise @eval.Invalid("unknown returned case")
    }
    if seen.contains(k) ||
      result.repetition < 1 ||
      result.repetition > request.repeat ||
      result.elapsed_ms < 0 ||
      result.checks.length() > 8192 {
      raise @eval.Invalid("invalid or duplicate result")
    }
    seen[k] = true
    if c.skip {
      if result.status != @eval.Skipped || !result.trace.is_empty() {
        raise @eval.Invalid("invalid skipped result")
      }
    } else {
      @eval.validate_trace(result.trace, max_events=request.limits.max_trace)
      if result.status == @eval.Pending ||
        result.status == @eval.Running ||
        result.status == @eval.Skipped {
        raise @eval.Invalid("nonterminal returned result")
      }
      if result.status == @eval.Passed {
        let replay = @eval.run(
            { ..dataset, cases: [c], },
            _ => {
              @eval.MockAgent::new(result.observations.map(o => @eval.Reply(o)))
            },
            limits=request.limits,
          )[0]
        if replay.status != @eval.Passed ||
          replay.checks != result.checks ||
          replay.elapsed_ms != result.elapsed_ms {
          raise @eval.Invalid("worker pass failed local verification")
        }
      }
    }
  }
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct ShardEvidence {
  worker : String
  shard : Int32
  succeeded : Bool
  elapsed_ms : Int32
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct DistributedResult {
  results : Array[@eval.CaseResult]
  shards : Array[ShardEvidence]
  wall_ms : Int32
}

///|
/// No automatic retries: a repeated remote request may repeat real Agent actions.
pub async fn distribute(
  source : String,
  run_id : String,
  workers : Array[WorkerEndpoint],
  id~ : String = "dataset",
  version~ : String = "1",
  limits~ : @eval.Limits = @eval.Limits::default(),
  repeat~ : Int32 = 1,
  concurrency~ : Int32 = 4,
  timeout_ms~ : Int32 = 60000,
) -> DistributedResult {
  let dataset = @eval.parse_jsonl(source, id~, version~)
  if run_id.trim().is_empty() ||
    run_id.length() > 128 ||
    timeout_ms < 1 ||
    timeout_ms > 86400000 {
    raise @eval.Invalid("invalid run id or remote timeout")
  }
  @eval.run(dataset, _ => @eval.MockAgent::new([]), limits~, repeat~) |> ignore
  if workers.is_empty() ||
    workers.length() > 64 ||
    concurrency < 1 ||
    concurrency > 64 {
    raise @eval.Invalid("workers/concurrency must be 1..64")
  }
  let names : Map[String, Bool] = Map([])
  for w in workers {
    if names.contains(w.name) {
      raise @eval.Invalid("duplicate worker name")
    }
    names[w.name] = true
  }
  let tasks : Array[async () -> (Array[@eval.CaseResult], ShardEvidence)] = []
  let start = @async.now()
  for i, worker in workers {
    let cases : Array[@eval.EvalCase] = []
    for index, c in dataset.cases {
      if index % workers.length() == i {
        cases.push(c)
      }
    }
    if cases.is_empty() {
      continue
    }
    let selected_lines : Array[String] = []
    for line in source.split("\n") {
      if line.trim().is_empty() {
        continue
      }
      if @json.parse(line) is { "id": String(case_id), .. } &&
        cases.iter().any(c => c.id == case_id) {
        selected_lines.push(line.to_owned())
      }
    }
    let request : ShardRequest = {
      schema: 1,
      run_id,
      shard_id: i,
      dataset_jsonl: selected_lines.join("\n"),
      dataset_id: id,
      dataset_version: version,
      case_ids: cases.map(c => c.id),
      limits,
      repeat,
    }
    tasks.push(async fn() {
      let started = @async.now()
      let (results, succeeded) = try {
        let payload = post_json_bounded(
          worker.url,
          @json.to_json(request),
          bearer=worker.token,
          timeout_ms~,
          max_bytes=8388608,
          allow_loopback=worker.loopback,
        )
        let response : ShardResponse = @json.from_json(payload)
        validate_shard(request, response)
        (response.results, true)
      } catch {
        _ =>
          (
            @eval.run(
              { ..dataset, cases, },
              _ => @eval.MockAgent::new([@eval.Fail("remote worker failed")]),
              limits~,
              repeat~,
            ),
            false,
          )
      }
      (
        results,
        ShardEvidence::{
          worker: worker.name,
          shard: i,
          succeeded,
          elapsed_ms: (@async.now() - started).to_int(),
        },
      )
    })
  }
  let completed = @async.all(tasks, max_concurrency=concurrency)
  let indexed : Map[String, @eval.CaseResult] = Map([])
  let shards : Array[ShardEvidence] = []
  for (rows, evidence) in completed {
    for row in rows {
      indexed[result_key(row.case_id, row.repetition)] = row
    }
    shards.push(evidence)
  }
  let results : Array[@eval.CaseResult] = []
  for repetition in 1..<=repeat {
    for c in dataset.cases {
      results.push(indexed[result_key(c.id, repetition)])
    }
  }
  { results, shards, wall_ms: (@async.now() - start).to_int(), }
}
