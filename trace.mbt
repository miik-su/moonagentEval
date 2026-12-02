///|
/// time_ms is relative to evaluation start, not a fabricated wall clock timestamp.
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct TraceEvent {
  sequence : Int32
  time_ms : Int32
  kind : String
  payload : Json
}

///|
pub fn validate_trace(
  events : Array[TraceEvent],
  max_events~ : Int32 = 1024,
) -> Unit raise EvalError {
  if events.length() < 2 || events.length() > max_events {
    raise Invalid("trace size outside budget")
  }
  let mut last_time = 0
  let mut awaiting_output = false
  for i, event in events {
    if event.sequence != i || event.time_ms < last_time {
      raise Invalid("trace order/time violation at \{i}")
    }
    if i == 0 {
      if event.kind != "start" {
        raise Invalid("trace must start with start")
      }
    } else if i == events.length() - 1 {
      if event.kind != "end" && event.kind != "error" {
        raise Invalid("trace must terminate")
      }
      if event.kind == "end" && awaiting_output {
        raise Invalid("trace has incomplete turn")
      }
    } else {
      match event.kind {
        "input" => {
          if awaiting_output {
            raise Invalid("input before previous output")
          }
          awaiting_output = true
        }
        "tool" => if !awaiting_output { raise Invalid("tool outside turn") }
        "output" => {
          if !awaiting_output {
            raise Invalid("output without input")
          }
          awaiting_output = false
        }
        _ => raise Invalid("invalid interior trace event")
      }
    }
    last_time = event.time_ms
  }
}

///|
/// Redacts every payload string, including free-form text and unknown secret keys.
/// Numeric/boolean structure remains available for diagnostics.
pub fn redact(value : Json) -> Json {
  match value {
    String(_) => "[redacted]"
    Object(fields) => {
      let safe : Map[String, Json] = Map([])
      for key, v in fields {
        safe[key] = redact(v)
      }
      Json::object(safe)
    }
    Array(values) => Json::array(values.map(redact))
    _ => value
  }
}

///|
/// Serialization always validates and redacts payloads. Raw traces stay in memory.
pub fn encode_trace(events : Array[TraceEvent]) -> String raise EvalError {
  validate_trace(events)
  @json.to_json(events.map(e => { ..e, payload: redact(e.payload), })).stringify()
}

///|
pub fn decode_trace(source : String) -> Array[TraceEvent] raise EvalError {
  if source.length() > 8388608 {
    raise Invalid("trace file exceeds budget")
  }
  let events : Array[TraceEvent] = @json.from_json(
    @json.parse(source, reject_duplicate_keys=true),
  ) catch {
    _ => raise Invalid("invalid trace JSON")
  }
  validate_trace(events)
  events
}
