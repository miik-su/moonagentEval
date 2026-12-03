///|
test "judge protocol rejects out of range fenced unknown duplicate fields" {
  assert_eq(
    @runtime.decode_verdict("{\"score\":0.75,\"reason\":\"clear\"}").score,
    0.75,
  )
  for
    bad in [
      "{\"score\":2,\"reason\":\"x\"}", "```json\n{}\n```", "{\"score\":1,\"reason\":\"\"}",
      "{\"score\":1,\"reason\":\"x\",\"pass\":true}", "{\"score\":0,\"score\":1,\"reason\":\"x\"}",
    ] {
    assert_true(
      try {
        @runtime.decode_verdict(bad) |> ignore
        false
      } catch {
        _ => true
      },
    )
  }
}

///|
async test "judge HTTP evidence remains subjective despite deterministic failure" {
  let server = @http.Server(@socket.Addr::parse("127.0.0.1:0"))
  defer server.close()
  @async.with_task_group(async fn(group) {
    let task = group.spawn(async fn() {
      let conn = server.accept()
      defer conn.close()
      conn.read_request() |> ignore
      conn.read_all() |> ignore
      conn.send_response(200, "OK")
      let reply : Json = {
        "model": "judge-fixture",
        "choices": [
          {
            "message": { "content": "{\"score\":1,\"reason\":\"looks good\"}" },
          },
        ],
      }
      conn.write(@utf8.encode(reply.stringify()))
      conn.end_response()
    })
    let agent = @runtime.ChatAgent::new(
      "http://" + server.local_addr().to_string() + "/judge",
      "judge",
      allow_loopback=true,
    )
    let c = @eval.EvalCase::new("x", null, true)
    let d : @eval.Dataset = { id: "d", version: "1", cases: [c], }
    let observation : @eval.Observation = {
      output: false,
      calls: [],
      state: null,
      elapsed_ms: 0,
      tokens: None,
    }
    let result = @eval.run(d, _ => {
        @eval.MockAgent::new([@eval.Reply(observation)])
      })[0]
    let evidence = @runtime.judge(
      agent,
      { id: "quality", version: "1", criteria: "helpfulness", },
      c,
      result,
    )
    assert_false(evidence.objective_passed)
    assert_eq(evidence.verdict.kind, @eval.Subjective)
    assert_eq(evidence.verdict.score, 1.0)
    assert_eq(result.status, @eval.Failed)
    task.wait()
  })
}
