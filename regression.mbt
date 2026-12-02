///|
/// A baseline carries case definitions, policies and limits, not just an arbitrary version label.
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct Baseline {
  schema : Int32
  dataset_id : String
  dataset_version : String
  definition : Json
  results : Array[CaseResult]
}

///|
pub fn baseline(
  dataset : Dataset,
  results : Array[CaseResult],
  limits~ : Limits = Limits::default(),
) -> Baseline {
  {
    schema: 1,
    dataset_id: dataset.id,
    dataset_version: dataset.version,
    definition: @json.to_json((dataset, limits)),
    results,
  }
}

///|
pub fn encode_baseline(value : Baseline) -> String {
  // Definitions and observations may include secrets; comparisons need their values.
  // Baselines are explicit private artifacts, unlike public reports.
  @json.to_json(value).stringify(indent=2)
}

///|
pub fn decode_baseline(source : String) -> Baseline raise EvalError {
  if source.length() > 33554432 {
    raise Invalid("baseline exceeds 32 Mi UTF-16 units")
  }
  let b : Baseline = @json.from_json(
    @json.parse(source, reject_duplicate_keys=true),
  ) catch {
    _ => raise Invalid("invalid baseline")
  }
  if b.schema != 1 {
    raise Invalid("unsupported baseline schema")
  }
  validate_results(b.results)
  b
}

///|
fn result_key(result : CaseResult) -> String {
  @json.to_json((result.case_id, result.repetition)).stringify()
}

///|
fn validate_results(results : Array[CaseResult]) -> Unit raise EvalError {
  let keys : Map[String, Bool] = Map([])
  if results.is_empty() {
    raise Invalid("baseline cannot be empty")
  }
  for result in results {
    let key = result_key(result)
    if keys.contains(key) ||
      result.repetition <= 0 ||
      result.elapsed_ms < 0 ||
      result.status == Pending ||
      result.status == Running {
      raise Invalid("duplicate or invalid baseline result")
    }
    keys[key] = true
  }
}

///|
#derive(Debug, Eq, ToJson)
pub(all) struct Regression {
  regressed : Array[String]
  recovered : Array[String]
  new_failures : Array[String]
  added : Array[String]
  removed : Array[String]
  success_delta : Double
  tool_accuracy_delta : Double?
}

///|
/// Changed definitions are rejected even if the dataset version string was not bumped.
/// Result identifiers use JSON [case_id, repetition] to avoid delimiter collisions.
pub fn compare(
  old : Baseline,
  current : Baseline,
) -> Regression raise EvalError {
  if old.schema != 1 ||
    current.schema != 1 ||
    old.dataset_id != current.dataset_id ||
    old.dataset_version != current.dataset_version ||
    old.definition != current.definition {
    raise Invalid(
      "incompatible baseline schema, dataset, definitions or limits",
    )
  }
  validate_results(old.results)
  validate_results(current.results)
  let previous : Map[String, CaseResult] = Map([])
  let seen : Map[String, Bool] = Map([])
  for r in old.results {
    previous[result_key(r)] = r
  }
  let regressed : Array[String] = []
  let recovered : Array[String] = []
  let new_failures : Array[String] = []
  let added : Array[String] = []
  let removed : Array[String] = []
  for r in current.results {
    let key = result_key(r)
    seen[key] = true
    match previous.get(key) {
      None => {
        added.push(key)
        if r.status != Passed && r.status != Skipped {
          new_failures.push(key)
        }
      }
      Some(p) => {
        if p.status == Passed && r.status != Passed {
          regressed.push(key)
        }
        if p.status != Passed && r.status == Passed {
          recovered.push(key)
        }
      }
    }
  }
  for key, _ in previous {
    if !seen.contains(key) {
      removed.push(key)
    }
  }
  let before = summarize(old.results)
  let after = summarize(current.results)
  {
    regressed,
    recovered,
    new_failures,
    added,
    removed,
    success_delta: after.passed.to_double() / after.total.to_double() -
    before.passed.to_double() / before.total.to_double(),
    tool_accuracy_delta: match
      (before.tool_accuracy.value, after.tool_accuracy.value) {
      (Some(b), Some(a)) => Some(a - b)
      _ => None
    },
  }
}
