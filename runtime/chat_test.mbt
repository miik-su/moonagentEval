///|
async test "live HTTP contract sends auth and parses tools without executing them" {
  let server = @http.Server(@socket.Addr::parse("127.0.0.1:0"))
  defer server.close()
  let endpoint = "http://" +
    server.local_addr().to_string() +
    "/v1/chat/completions"
  @async.with_task_group(async fn(group) {
    let service = group.spawn(async fn() {
      let conn = server.accept()
      defer conn.close()
      let req = conn.read_request()
      assert_eq(
        req.headers.get(@http.CaseInsensitiveString("Authorization")),
        Some("Bearer local-test-key"),
      )
      let request = @json.parse(@utf8.decode(conn.read_all()))
      guard request
        is { "model": String("fixture"), "messages": Array(messages), .. } &&
        messages.length() == 4 else {
        fail("bad request")
      }
      conn.send_response(
        200,
        "OK",
        extra_headers=Map::from_array([
          (@http.CaseInsensitiveString("Content-Type"), "application/json"),
        ]),
      )
      conn.write(
        @utf8.encode(
          (
            #|{"model":"fixture-v1","choices":[{"message":{"content":"ok","tool_calls":[{"type":"function","function":{"name":"weather","arguments":"{\"city\":\"Beijing\"}"}}]}}],"usage":{"total_tokens":7}}
          ),
        ),
      )
      conn.end_response()
    })
    let agent = @runtime.ChatAgent::new(
      endpoint,
      "fixture",
      key="local-test-key",
      allow_loopback=true,
    )
    let observation = @runtime.AsyncAgent::respond(agent, "next", [
      "first", "answer",
    ])
    assert_eq(observation.tokens, Some(7))
    assert_eq(observation.calls[0].arguments, { "city": "Beijing" })
    assert_eq(observation.calls[0].result, Json::null())
    service.wait()
  })
}

///|
test "completion rejects invalid JSON arguments and insecure remote endpoints" {
  assert_true(
    try {
      @runtime.ChatAgent::new("http://example.com/v1", "m") |> ignore
      false
    } catch {
      _ => true
    },
  )
  let bad : Json = {
    "choices": [
      {
        "message": {
          "content": null,
          "tool_calls": [
            {
              "type": "function",
              "function": { "name": "tool", "arguments": "not json" },
            },
          ],
        },
      },
    ],
  }
  assert_true(
    try {
      @runtime.decode_completion(bad) |> ignore
      false
    } catch {
      _ => true
    },
  )
}
