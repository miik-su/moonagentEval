///|
/// Explicit endpoints only; cleartext is restricted to an opted-in loopback test server.
pub fn validate_endpoint(
  endpoint : String,
  allow_loopback~ : Bool = false,
) -> Unit raise @eval.EvalError {
  if endpoint.contains("\r") ||
    endpoint.contains("\n") ||
    endpoint.contains("@") ||
    endpoint.contains("#") {
    raise @eval.Invalid("invalid endpoint")
  }
  if endpoint.has_prefix("https://") && endpoint.length() > 8 {
    return
  }
  if allow_loopback &&
    (
      endpoint.has_prefix("http://127.0.0.1:") ||
      endpoint.has_prefix("http://localhost:")
    ) {
    return
  }
  raise @eval.Invalid(
    "HTTPS endpoint required (explicit loopback opt-in for tests)",
  )
}

///|
/// No redirects, retries or response-body logging. A single deadline covers connect/read.
pub async fn post_json_bounded(
  endpoint : String,
  payload : Json,
  bearer~ : String = "",
  timeout_ms~ : Int32 = 30000,
  max_bytes~ : Int32 = 1048576,
  allow_loopback~ : Bool = false,
) -> Json {
  validate_endpoint(endpoint, allow_loopback~)
  if timeout_ms <= 0 ||
    timeout_ms > 86400000 ||
    max_bytes <= 0 ||
    max_bytes > 8388608 ||
    bearer.contains("\r") ||
    bearer.contains("\n") {
    raise @eval.Invalid("invalid HTTP limits or bearer")
  }
  let encoded = @utf8.encode(payload.stringify())
  if encoded.length() > max_bytes {
    raise @eval.Invalid("HTTP request exceeds byte budget")
  }
  @async.with_timeout(
    timeout_ms,
    async fn() {
      let headers : @http.Headers = Map::from_array([
        (@http.CaseInsensitiveString("Content-Type"), "application/json"),
      ])
      if !bearer.is_empty() {
        headers[@http.CaseInsensitiveString("Authorization")] = "Bearer " +
          bearer
      }
      let connection = @http.post_stream(endpoint, headers~)
      defer connection.close()
      connection.write(encoded)
      let response = connection.end_request()
      if response.code < 200 || response.code >= 300 {
        raise @eval.AdapterFailure("HTTP status \{response.code}; body omitted")
      }
      let buffer = @buffer.Buffer()
      for ;; {
        guard connection.read() is Some(bytes) else { break }
        if bytes.length() > max_bytes - buffer.length() {
          raise @eval.AdapterFailure("HTTP response exceeds byte budget")
        }
        buffer.write_bytesview(bytes)
      }
      @json.parse(@utf8.decode(buffer.to_bytes()), reject_duplicate_keys=true)
    },
    error=@eval.AdapterTimeout,
  )
}
