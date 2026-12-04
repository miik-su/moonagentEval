///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct CaseResult {
  case_id : String
  repetition : Int32
  status : Status
  checks : Array[Check]
  trace : Array[TraceEvent]
  observations : Array[Observation]
  elapsed_ms : Int32
}

///|
priv suberror Stop {
  Stop(Status)
}

///|
fn enforce(
  checks : Array[Check],
  passed : Bool,
  message : String,
) -> Unit raise Stop {
  checks.push({ category: "constraint", message, passed, })
  if !passed {
    raise Stop(Failed)
  }
}

///|
fn append_event(
  events : Array[TraceEvent],
  kind : String,
  payload : Json,
  time_ms : Int32,
  limits : Limits,
) -> Unit raise Stop {
  // Reserve a slot for the terminal event, even on budget failure.
  if events.length() >= limits.max_trace - 1 {
    raise Stop(Failed)
  }
  events.push({ sequence: events.length(), time_ms, kind, payload, })
}

///|
fn[A : AgentAdapter] run_case(
  c : EvalCase,
  factory : (EvalCase) -> A raise,
  limits : Limits,
  repetition : Int32,
  scorer : (EvalCase, Observation) -> Array[Check] raise,
) -> CaseResult {
  if c.skip {
    return {
      case_id: c.id,
      repetition,
      status: Skipped,
      checks: [],
      trace: [],
      observations: [],
      elapsed_ms: 0,
    }
  }
  let checks : Array[Check] = []
  let events : Array[TraceEvent] = [
    { sequence: 0, time_ms: 0, kind: "start", payload: null, },
  ]
  let observations : Array[Observation] = []
  let history : Array[Json] = []
  let calls : Array[ToolCall] = []
  let mut elapsed = 0
  let mut output_size = 0
  let mut status = Running
  try {
    let inputs = [c.input] + c.turns
    enforce(checks, inputs.length() <= limits.max_steps, "turn budget")
    enforce(
      checks,
      @json.to_json(inputs).stringify().length() <= limits.max_input,
      "input budget",
    )
    let agent = factory(c)
    for input in inputs {
      append_event(events, "input", input, elapsed, limits)
      let reply = snapshot_observation(
        agent.respond(snapshot_json(input), history.map(snapshot_json)),
      )
      if reply.elapsed_ms < 0 || (reply.tokens is Some(t) && t < 0) {
        raise Invalid("negative observation accounting")
      }
      if reply.elapsed_ms > limits.timeout_ms - elapsed {
        raise AdapterTimeout
      }
      elapsed += reply.elapsed_ms
      enforce(
        checks,
        @json.to_json(reply).stringify().length() <=
        limits.max_output - output_size,
        "output budget",
      )
      output_size += @json.to_json(reply).stringify().length()
      enforce(
        checks,
        calls.length() + reply.calls.length() + inputs.length() <=
        limits.max_steps,
        "step budget",
      )
      if c.allowed_tools is Some(allowed) {
        for call in reply.calls {
          enforce(checks, allowed.contains(call.name), "allowed tool policy")
        }
      }
      for call in reply.calls {
        append_event(events, "tool", @json.to_json(call), elapsed, limits)
        calls.push(call)
      }
      append_event(events, "output", reply.output, elapsed, limits)
      history.push(input)
      history.push(reply.output)
      observations.push(reply)
    }
    let final_observation = observations[observations.length() - 1]
    checks.append(check_assertions(c.rules, final_observation.output))
    checks.append(check_tools(c.expected_calls, calls, c.mode))
    checks.append(scorer(c, final_observation))
    status = if checks.iter().all(c => c.passed) { Passed } else { Failed }
  } catch {
    Stop(s) => {
      status = s
      checks.push({
        category: "constraint",
        message: "execution stopped by resource guard",
        passed: false,
      })
    }
    ResourceLimit => {
      status = Failed
      checks.push({
        category: "constraint",
        message: "async acquisition resource guard",
        passed: false,
      })
    }
    AdapterTimeout => {
      status = Timeout
      checks.push({
        category: "execution",
        message: "adapter timeout",
        passed: false,
      })
    }
    _ => {
      status = ExecutionError
      checks.push({
        category: "execution",
        message: "adapter, scorer or observation error (detail omitted)",
        passed: false,
      })
    }
  }
  let kind = if status == Passed ||
    (status == Failed && events[events.length() - 1].kind == "output") {
    "end"
  } else {
    "error"
  }
  events.push({
    sequence: events.length(),
    time_ms: elapsed,
    kind,
    payload: @json.to_json(status),
  })
  {
    case_id: c.id,
    repetition,
    status,
    checks,
    trace: events,
    observations,
    elapsed_ms: elapsed,
  }
}

///|
/// Run every case independently; each repetition constructs a new adapter session.
/// Scorers can inspect final state as well as output, and return additional named checks.
pub fn[A : AgentAdapter] run(
  dataset : Dataset,
  factory : (EvalCase) -> A raise,
  limits~ : Limits = Limits::default(),
  repeat~ : Int32 = 1,
  scorer~ : (EvalCase, Observation) -> Array[Check] raise = (_, _) => [],
) -> Array[CaseResult] raise EvalError {
  limits.validate()
  if repeat <= 0 ||
    repeat > 100 ||
    dataset.cases.is_empty() ||
    dataset.cases.length() > 10000 ||
    dataset.cases.length() * repeat > 10000 {
    raise Invalid("repeat must be 1..100 with at most 10000 total evaluations")
  }
  let seen : Map[String, Bool] = Map([])
  for c in dataset.cases {
    if c.id.trim().is_empty() || seen.contains(c.id) {
      raise Invalid("blank or duplicate case id")
    }
    seen[c.id] = true
  }
  let results : Array[CaseResult] = []
  for repetition in 1..<=repeat {
    for c in dataset.cases {
      results.push(run_case(c, factory, limits, repetition, scorer))
    }
  }
  results
}
