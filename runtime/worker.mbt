///|
async fn body_json(conn : @http.ServerConnection, max_bytes : Int32) -> Json {
  let buffer = @buffer.Buffer()
  for ;; {
    guard conn.read() is Some(bytes) else { break }
    if bytes.length() > max_bytes - buffer.length() {
      raise @eval.Invalid("worker request exceeds budget")
    }
    buffer.write_bytesview(bytes)
  }
  @json.parse(@utf8.decode(buffer.to_bytes()), reject_duplicate_keys=true)
}

///|
/// Shared implementation for actual services and HTTP contract tests.
pub async fn handle_worker(
  request : @http.RequestHeader,
  conn : @http.ServerConnection,
  token : String,
  executor : async (@eval.Dataset, @eval.Limits, Int32) -> Array[
    @eval.CaseResult,
  ],
) -> Unit {
  if token.length() < 16 || token.length() > 512 {
    raise @eval.Invalid("invalid worker token")
  }
  if request.meth != @http.Post || request.path != "/evaluate" {
    conn.send_response(404, "Not Found")
    conn.end_response()
    return
  }
  if request.headers.get(@http.CaseInsensitiveString("Authorization")) !=
    Some("Bearer " + token) {
    conn.send_response(401, "Unauthorized")
    conn.end_response()
    return
  }
  let (code, body) = try {
    let shard : ShardRequest = @json.from_json(body_json(conn, 8388608))
    let results = executor(shard_dataset(shard), shard.limits, shard.repeat)
    let response : ShardResponse = {
      schema: 1,
      run_id: shard.run_id,
      shard_id: shard.shard_id,
      results,
    }
    let body = @json.to_json(response).stringify()
    if @utf8.encode(body).length() > 8388608 {
      raise @eval.Invalid("worker response exceeds budget")
    }
    (200, body)
  } catch {
    _ => (400, "{\"error\":\"worker request or execution failed\"}")
  }
  conn.send_response(
    code,
    if code == 200 {
      "OK"
    } else {
      "Bad Request"
    },
    extra_headers=Map::from_array([
      (@http.CaseInsensitiveString("Content-Type"), "application/json"),
    ]),
  )
  conn.write(@utf8.encode(body))
  conn.end_response()
}

///|
/// Loopback listener; remote use requires an HTTPS reverse proxy with the same bearer.
pub async fn serve_worker(
  address : String,
  token : String,
  executor : async (@eval.Dataset, @eval.Limits, Int32) -> Array[
    @eval.CaseResult,
  ],
) -> Unit {
  if !address.has_prefix("127.0.0.1:") ||
    token.length() < 16 ||
    token.length() > 512 {
    raise @eval.Invalid("worker binds loopback and requires an explicit token")
  }
  let server = @http.Server(@socket.Addr::parse(address))
  defer server.close()
  server.run_forever(
    async fn(request, conn) {
      defer conn.close()
      @async.with_timeout(120000, async fn() {
        handle_worker(request, conn, token, executor)
      })
    },
    max_connections=8,
    allow_failure=true,
  )
}
