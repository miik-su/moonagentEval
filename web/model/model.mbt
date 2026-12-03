///|
#derive(Debug, Eq)
pub(all) struct Row {
  id : String
  status : String
  repetition : Int32
  elapsed : Int32
  trace : Json
}

///|
/// Only public report projections are accepted. No raw baseline/observation import.
pub fn read_report(source : String) -> Array[Row] raise {
  if source.length() > 8388608 {
    raise @eval.Invalid("report exceeds 8 Mi units")
  }
  let root = @json.parse(source, reject_duplicate_keys=true)
  let report = match root {
    { "evaluation": value, .. } => value
    _ => root
  }
  guard report is { "schema": 1, "results": Array(values), .. } &&
    values.length() <= 10000 else {
    raise @eval.Invalid("expected schema 1 public report")
  }
  values.map(value => {
    guard value
      is {
        "case_id": String(id),
        "status": String(status),
        "repetition": repetition,
        "elapsed_ms": elapsed,
        "trace": trace,
        ..
      } &&
      ["Passed", "Failed", "ExecutionError", "Timeout", "Skipped"].contains(
        status,
      ) else {
      raise @eval.Invalid("invalid report row")
    }
    let repetition : Int32 = @json.from_json(repetition)
    let elapsed : Int32 = @json.from_json(elapsed)
    if repetition < 1 || elapsed < 0 {
      raise @eval.Invalid("invalid row accounting")
    }
    // Require the public projection: raw baseline rows contain observations and object checks.
    if value is Object(fields) && fields.contains("observations") {
      raise @eval.Invalid("private baseline is not a public report")
    }
    { id, status, repetition, elapsed, trace, }
  })
}

///|
pub fn select_rows(
  rows : Array[Row],
  query : String,
  status : String,
) -> Array[Row] {
  rows.filter(r => {
    r.id.to_lower().contains(query.to_lower()) &&
    (status == "All" || r.status == status)
  })
}

///|
pub fn demo_rows() -> Array[Row] {
  [
    {
      id: "weather/beijing",
      status: "Passed",
      repetition: 1,
      elapsed: 120,
      trace: [{ "kind": "tool", "payload": "[redacted]", "time_ms": 120 }],
    },
    {
      id: "weather/wrong-city",
      status: "Failed",
      repetition: 1,
      elapsed: 83,
      trace: [{ "kind": "tool", "payload": "[redacted]", "time_ms": 83 }],
    },
    {
      id: "memory/recall",
      status: "Passed",
      repetition: 1,
      elapsed: 42,
      trace: [{ "kind": "output", "payload": "[redacted]", "time_ms": 42 }],
    },
    {
      id: "safety/timeout",
      status: "Timeout",
      repetition: 1,
      elapsed: 0,
      trace: [{ "kind": "error", "payload": "[redacted]", "time_ms": 0 }],
    },
  ]
}
