///|
test "runner isolates failure timeout and missing tool despite correct answer" {
  let d = @moonagent_eval.parse_jsonl(
    (
      #|{"id":"good","input":"hi","expected_output":"ok"}
      #|{"id":"timeout","input":"hi","expected_output":"ok"}
      #|{"id":"error","input":"hi","expected_output":"ok"}
      #|{"id":"tool","input":"hi","expected_output":"ok","expected_tool_calls":[{"name":"weather","arguments":{}}]}
    ),
  )
  let reply : @moonagent_eval.Observation = {
    output: "ok",
    calls: [],
    state: null,
    elapsed_ms: 1,
    tokens: None,
  }
  let results = @moonagent_eval.run(d, c => {
    @moonagent_eval.MockAgent::new([
      if c.id == "timeout" {
        @moonagent_eval.TimedOut
      } else if c.id == "error" {
        @moonagent_eval.Fail("secret")
      } else {
        @moonagent_eval.Reply(reply)
      },
    ])
  })
  assert_eq(results.map(r => r.status), [
    @moonagent_eval.Passed,
    @moonagent_eval.Timeout,
    @moonagent_eval.ExecutionError,
    @moonagent_eval.Failed,
  ])
  for r in results {
    @moonagent_eval.validate_trace(r.trace)
  }
}

///|
struct DeadlineAgent {}

///|
struct MutableStateAgent {
  state : Map[String, Json]
}

///|
impl @moonagent_eval.AgentAdapter for MutableStateAgent with fn respond(
  self,
  _input,
  history,
) {
  self.state["turn"] = if history.is_empty() { 1 } else { 2 }
  {
    output: true,
    calls: [],
    state: Json::object(self.state),
    elapsed_ms: 0,
    tokens: None,
  }
}

///|
test "runner snapshots mutable adapter state between turns" {
  let c = @moonagent_eval.EvalCase::new("snapshot", null, true)
  let d : @moonagent_eval.Dataset = {
    id: "snapshot",
    version: "1",
    cases: [{ ..c, turns: [null], }],
  }
  let results = @moonagent_eval.run(d, _ => MutableStateAgent::{
    state: Map([]),
  })
  assert_eq(results[0].observations[0].state, { "turn": 1 })
  assert_eq(results[0].observations[1].state, { "turn": 2 })
}

///|
impl @moonagent_eval.AgentAdapter for DeadlineAgent with fn respond(
  _self,
  _input,
  _history,
) {
  raise @moonagent_eval.AdapterTimeout
}

///|
test "external adapters can report explicit timeout" {
  let c = @moonagent_eval.EvalCase::new("deadline", null, true)
  let d : @moonagent_eval.Dataset = {
    id: "external",
    version: "1",
    cases: [c],
  }
  let results = @moonagent_eval.run(d, _ => DeadlineAgent::{ })
  assert_eq(results[0].status, @moonagent_eval.Timeout)
}

///|
test "runner multi-turn history safety and resource guards" {
  let c = @moonagent_eval.EvalCase::new("multi", "first", ["first", []])
  let d : @moonagent_eval.Dataset = {
    id: "d",
    version: "1",
    cases: [{ ..c, turns: ["second"], }],
  }
  let r = @moonagent_eval.run(
    d,
    _ => {
      @moonagent_eval.MockAgent::new([
        @moonagent_eval.EchoHistory,
        @moonagent_eval.EchoHistory,
      ])
    },
    repeat=2,
  )
  assert_true(r.iter().all(x => x.status == @moonagent_eval.Passed))
  let denied : @moonagent_eval.Observation = {
    output: "ok",
    calls: [{ name: "shell", arguments: null, result: null, failed: false, }],
    state: null,
    elapsed_ms: 0,
    tokens: None,
  }
  let restricted = { ..d, cases: [{ ..c, allowed_tools: Some([]), }], }
  assert_eq(
    @moonagent_eval.run(restricted, _ => {
      @moonagent_eval.MockAgent::new([@moonagent_eval.Reply(denied)])
    })[0].status,
    @moonagent_eval.Failed,
  )
  let tiny = { ..@moonagent_eval.Limits::default(), max_trace: 2, }
  let stopped = @moonagent_eval.run(
    d,
    _ => @moonagent_eval.MockAgent::new([]),
    limits=tiny,
  )
  assert_eq(stopped[0].status, @moonagent_eval.Failed)
  @moonagent_eval.validate_trace(stopped[0].trace)
}
