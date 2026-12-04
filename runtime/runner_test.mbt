///|
struct SlowAgent {
  delay : Int32
}

///|
impl @runtime.AsyncAgent for SlowAgent with fn respond(self, _input, _history) {
  @async.sleep(self.delay)
  { output: true, calls: [], state: null, elapsed_ms: 999, tokens: None, }
}

///|
async test "async deadlines isolate timeout preserve order and replace claimed timing" {
  let c = @eval.EvalCase::new("slow", null, true)
  let d : @eval.Dataset = {
    id: "async",
    version: "1",
    cases: [c, { ..c, id: "fast", }],
  }
  let results = @runtime.run_async(
    d,
    c => SlowAgent::{ delay: if c.id == "slow" { 500 } else { 1 }, },
    limits={ ..@eval.Limits::default(), timeout_ms: 100, },
    concurrency=2,
  )
  assert_eq(results.map(r => r.status), [@eval.Timeout, @eval.Passed])
  assert_true(results[1].elapsed_ms < 999)
}

///|
async test "async trace preflight stops before calling an agent" {
  let c = @eval.EvalCase::new("trace-budget", null, true)
  let dataset : @eval.Dataset = { id: "budget", version: "1", cases: [c], }
  let results = @runtime.run_async(dataset, _ => SlowAgent::{ delay: 500, }, limits={
    ..@eval.Limits::default(),
    max_trace: 3,
  })
  assert_eq(results[0].status, @eval.Failed)
  @eval.validate_trace(results[0].trace)
}
