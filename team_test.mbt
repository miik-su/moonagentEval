///|
test "team attribution handoffs terminal actor and permission boundaries" {
  let spec : @moonagent_eval.TeamSpec = {
    participants: [
      { id: "researcher", role: "research", allowed_tools: ["search"], },
      { id: "writer", role: "answer", allowed_tools: [], },
    ],
    required_handoffs: [("researcher", "writer")],
    final_actor: "writer",
    max_events: 10,
  }
  let events : Array[@moonagent_eval.TeamEvent] = [
    {
      sequence: 0,
      actor: "researcher",
      recipient: Some("writer"),
      kind: "message",
      payload: "evidence",
    },
    {
      sequence: 1,
      actor: "writer",
      recipient: None,
      kind: "final",
      payload: "answer",
    },
  ]
  assert_true(@moonagent_eval.evaluate_team(spec, events).passed)
  assert_false(
    @moonagent_eval.evaluate_team(spec, [
      { ..events[0], actor: "unknown", },
      events[1],
    ]).passed,
  )
  assert_false(@moonagent_eval.evaluate_team(spec, [events[1]]).passed)
  let forbidden : @moonagent_eval.TeamEvent = {
    sequence: 1,
    actor: "writer",
    recipient: None,
    kind: "tool",
    payload: {
      "name": "search",
      "arguments": {},
      "result": null,
      "failed": false,
    },
  }
  let denied = @moonagent_eval.evaluate_team(spec, [
    events[0],
    forbidden,
    { ..events[1], sequence: 2, },
  ])
  assert_false(denied.passed)
  assert_eq(denied.tool_calls_by_actor["writer"], 1)
}
