///|
async test "distributed HTTP shards preserve order and isolate unauthorized worker" {
  let source =
    #|{"id":"a","input":null,"expected_output":true}
    #|{"id":"b","input":null,"expected_output":true}
  let first = @http.Server(@socket.Addr::parse("127.0.0.1:0"))
  let second = @http.Server(@socket.Addr::parse("127.0.0.1:0"))
  defer first.close()
  defer second.close()
  let token = "local-worker-test-token"
  @async.with_task_group(async fn(group) {
    let tasks = [first, second].map(server => {
      group.spawn(async fn() {
        let conn = server.accept()
        defer conn.close()
        let request = conn.read_request()
        @runtime.handle_worker(request, conn, token, async fn(
          dataset,
          limits,
          repeat,
        ) {
          @async.pause()
          let o : @eval.Observation = {
            output: true,
            calls: [],
            state: null,
            elapsed_ms: 1,
            tokens: None,
          }
          @eval.run(
            dataset,
            _ => @eval.MockAgent::new([@eval.Reply(o)]),
            limits~,
            repeat~,
          )
        })
      })
    })
    let workers = [
      @runtime.WorkerEndpoint::new(
        "first",
        "http://" + first.local_addr().to_string() + "/evaluate",
        token,
        allow_loopback=true,
      ),
      @runtime.WorkerEndpoint::new(
        "second",
        "http://" + second.local_addr().to_string() + "/evaluate",
        "wrong-but-long-token",
        allow_loopback=true,
      ),
    ]
    let result = @runtime.distribute(
      source,
      "integration",
      workers,
      concurrency=2,
      timeout_ms=2000,
    )
    assert_eq(result.results.map(r => r.case_id), ["a", "b"])
    assert_eq(result.results.map(r => r.status), [
      @eval.Passed,
      @eval.ExecutionError,
    ])
    assert_true(result.shards[0].succeeded)
    assert_false(result.shards[1].succeeded)
    for task in tasks {
      task.wait()
    }
  })
}
