///|
test "recordings accept nullable and omitted optional telemetry" {
  for tokens in [",\"tokens\":null", "", ",\"tokens\":12"] {
    let source = "{\"x\":[{\"reply\":{\"output\":true,\"calls\":[],\"state\":null,\"elapsed_ms\":1" +
      tokens +
      "}}]}"
    let scripts = @moonagent_eval.parse_recordings(source)
    let agent = @moonagent_eval.MockAgent::new(scripts["x"])
    assert_eq(
      @moonagent_eval.AgentAdapter::respond(agent, null, []).output,
      true,
    )
  }
}
