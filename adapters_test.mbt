///|
test "mock scripts fault injection and independent sessions" {
  let tool : @moonagent_eval.MockTool = {
    name: "weather",
    result: "sunny",
    failed: false,
  }
  assert_eq(tool.invoke({ "city": "Beijing" }).name, "weather")
  let steps = [@moonagent_eval.EchoHistory, @moonagent_eval.TimedOut]
  let a = @moonagent_eval.MockAgent::new(steps)
  let b = @moonagent_eval.MockAgent::new(steps)
  assert_eq(
    @moonagent_eval.AgentAdapter::respond(a, "input", ["previous"]).output,
    ["previous"],
  )
  assert_true(
    try {
      @moonagent_eval.AgentAdapter::respond(a, null, []) |> ignore
      false
    } catch {
      _ => true
    },
  )
  assert_eq(@moonagent_eval.AgentAdapter::respond(b, null, []).output, [])
  let recordings = @moonagent_eval.parse_recordings(
    "{\"one\":[{\"timeout\":true}]}",
  )
  assert_eq(recordings.length(), 1)
}
