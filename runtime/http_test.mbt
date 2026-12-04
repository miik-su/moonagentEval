///|
async test "HTTP transport bounds responses hides error bodies and cancels stalled reads" {
  for scenario in ["status", "size", "timeout"] {
    let server = @http.Server(@socket.Addr::parse("127.0.0.1:0"))
    defer server.close()
    @async.with_task_group(async fn(group) {
      let task = group.spawn(async fn() {
        let conn = server.accept()
        defer conn.close()
        conn.read_request() |> ignore
        conn.read_all() |> ignore
        if scenario == "timeout" {
          @async.sleep(100)
        }
        conn.send_response(
          if scenario == "status" {
            503
          } else {
            200
          },
          "Fixture",
        )
        let body = if scenario == "size" {
          "{\"padding\":\"abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyz\"}"
        } else {
          "{\"error\":\"credential-secret\"}"
        }
        try {
          conn.write(@utf8.encode(body))
          conn.end_response()
        } catch {
          _ => ()
        }
      })
      let outcome = try {
        @runtime.post_json_bounded(
          "http://" + server.local_addr().to_string() + "/chat",
          {},
          bearer="credential-secret",
          timeout_ms=if scenario == "timeout" { 20 } else { 1000 },
          max_bytes=64,
          allow_loopback=true,
        )
        |> ignore
        "unexpected success"
      } catch {
        @eval.AdapterTimeout => "timeout"
        @eval.AdapterFailure(message) => message
        _ => "unexpected failure"
      }
      assert_false(outcome.contains("credential-secret"))
      assert_true(
        if scenario == "status" {
          outcome.contains("503")
        } else if scenario == "size" {
          outcome.contains("byte budget")
        } else {
          outcome == "timeout"
        },
      )
      task.wait()
    })
  }
}
