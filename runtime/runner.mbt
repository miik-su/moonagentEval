///|
/// Async I/O is cooperatively cancellable; CPU-bound untrusted code still needs isolation.
pub(open) trait AsyncAgent {
  async fn respond(Self, Json, Array[Json]) -> @eval.Observation
}

///|
fn clone_json(value : Json) -> Json raise {
  @json.parse(value.stringify(), reject_duplicate_keys=true)
}

///|
async fn[A : AsyncAgent] acquire(
  c : @eval.EvalCase,
  factory : (@eval.EvalCase) -> A raise,
  limits : @eval.Limits,
) -> Array[@eval.MockStep] {
  let steps : Array[@eval.MockStep] = []
  if c.skip {
    return steps
  }
  let inputs = [c.input] + c.turns
  // Preflight through the core so no network request precedes a failed input guard.
  if inputs.length() > limits.max_steps ||
    @json.to_json(inputs).stringify().length() > limits.max_input {
    return steps
  }
  let history : Array[Json] = []
  let mut elapsed = 0
  let mut output_size = 0
  let mut call_count = 0
  let mut event_count = 2
  try {
    let agent = factory(c)
    for input in inputs {
      if event_count + 2 > limits.max_trace {
        steps.push(@eval.Limited)
        break
      }
      let start = @async.now()
      let reply = @async.with_timeout(
        limits.timeout_ms - elapsed,
        async fn() { agent.respond(clone_json(input), history.map(clone_json)) },
        error=@eval.AdapterTimeout,
      )
      let measured = (@async.now() - start).to_int()
      // Deep decode snapshots any mutable JSON owned by the adapter.
      let frozen : @eval.Observation = @json.from_json(@json.to_json(reply))
      let frozen = { ..frozen, elapsed_ms: measured, }
      steps.push(@eval.Reply(frozen))
      elapsed += measured
      output_size += @json.to_json(frozen).stringify().length()
      call_count += frozen.calls.length()
      event_count += 2 + frozen.calls.length()
      let denied = match c.allowed_tools {
        Some(allowed) =>
          frozen.calls.iter().any(call => !allowed.contains(call.name))
        None => false
      }
      if elapsed >= limits.timeout_ms ||
        output_size > limits.max_output ||
        call_count + inputs.length() > limits.max_steps ||
        event_count > limits.max_trace ||
        denied {
        if elapsed >= limits.timeout_ms {
          steps.push(@eval.TimedOut)
        }
        break
      }
      if frozen.tokens is Some(tokens) && tokens < 0 {
        break
      }
      history.push(clone_json(input))
      history.push(clone_json(frozen.output))
    }
  } catch {
    @eval.AdapterTimeout => steps.push(@eval.TimedOut)
    _ => steps.push(@eval.Fail("async adapter failed; details omitted"))
  }
  steps
}

///|
/// Bounds in-flight cases and returns results in dataset/repetition order.
/// Observations are scored by the same core runner as offline recordings.
pub async fn[A : AsyncAgent] run_async(
  dataset : @eval.Dataset,
  factory : (@eval.EvalCase) -> A raise,
  limits~ : @eval.Limits = @eval.Limits::default(),
  repeat~ : Int32 = 1,
  concurrency~ : Int32 = 4,
  scorer~ : (@eval.EvalCase, @eval.Observation) -> Array[@eval.Check] raise = (
    _,
    _,
  ) => [],
) -> Array[@eval.CaseResult] {
  limits.validate()
  if concurrency < 1 || concurrency > 64 {
    raise @eval.Invalid("concurrency must be 1..64")
  }
  // Reuse core identity/repeat validation before creating any sessions.
  @eval.run(dataset, _ => @eval.MockAgent::new([]), limits~, repeat~) |> ignore
  let tasks : Array[async () -> @eval.CaseResult] = []
  for repetition in 1..<=repeat {
    for c in dataset.cases {
      let current = c
      let ordinal = repetition
      tasks.push(async fn() {
        let steps = acquire(current, factory, limits)
        let single : @eval.Dataset = { ..dataset, cases: [current], }
        let result = @eval.run(
            single,
            _ => @eval.MockAgent::new(steps),
            limits~,
            scorer~,
          )[0]
        { ..result, repetition: ordinal, }
      })
    }
  }
  @async.all(tasks, max_concurrency=concurrency)
}
