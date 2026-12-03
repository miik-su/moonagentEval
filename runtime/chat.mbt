///|
/// Configuration deliberately has no serialization/debug derivation: keys stay out of reports.
pub struct ChatAgent {
  endpoint : String
  model : String
  key : String
  system : String
  tools : Array[Json]
  timeout_ms : Int32
  allow_loopback : Bool
}

///|
pub fn ChatAgent::new(
  endpoint : String,
  model : String,
  key~ : String = "",
  system~ : String = "You are a helpful assistant.",
  tools~ : Array[Json] = [],
  timeout_ms~ : Int32 = 30000,
  allow_loopback~ : Bool = false,
) -> ChatAgent raise @eval.EvalError {
  validate_endpoint(endpoint, allow_loopback~)
  if model.trim().is_empty() ||
    model.length() > 256 ||
    timeout_ms <= 0 ||
    timeout_ms > 86400000 {
    raise @eval.Invalid("invalid model or timeout")
  }
  {
    endpoint,
    model,
    key,
    system,
    tools: tools.copy(),
    timeout_ms,
    allow_loopback,
  }
}

///|
fn message_text(value : Json) -> String {
  match value {
    String(s) => s
    _ => value.stringify()
  }
}

///|
/// Public for contract inspection; no credentials are part of the request body.
pub fn ChatAgent::request(
  self : ChatAgent,
  input : Json,
  history : Array[Json],
) -> Json {
  let messages : Array[Json] = [
    { "role": "system", "content": Json::string(self.system) },
  ]
  for i, content in history {
    messages.push({
      "role": Json::string(if i % 2 == 0 { "user" } else { "assistant" }),
      "content": Json::string(message_text(content)),
    })
  }
  messages.push({ "role": "user", "content": Json::string(message_text(input)) })
  let fields : Map[String, Json] = {
    "model": Json::string(self.model),
    "messages": Json::array(messages),
    "stream": false,
  }
  if !self.tools.is_empty() {
    fields["tools"] = Json::array(self.tools.copy())
  }
  Json::object(fields)
}

///|
/// Decodes Chat Completions tool *requests*. It never pretends to execute those tools.
pub fn decode_completion(
  value : Json,
  elapsed_ms~ : Int32 = 0,
) -> @eval.Observation raise {
  guard value is { "choices": Array([first, ..]), .. } &&
    first is { "message": Object(message), .. } else {
    raise @eval.AdapterFailure("missing completion message")
  }
  if message.get("refusal") is Some(String(_)) {
    raise @eval.AdapterFailure("provider refusal")
  }
  let output = match message.get("content") {
    Some(String(s)) => Json::string(s)
    Some(Null) | None => Json::null()
    _ => raise @eval.AdapterFailure("unsupported completion content")
  }
  let calls : Array[@eval.ToolCall] = []
  if message.get("tool_calls") is Some(raw) {
    guard raw is Array(list) && list.length() <= 128 else {
      raise @eval.AdapterFailure("invalid tool requests")
    }
    for call in list {
      guard call
        is {
          "type": String("function"),
          "function": {
            "name": String(name),
            "arguments": String(arguments),
            ..
          },
          ..
        } &&
        !name.trim().is_empty() else {
        raise @eval.AdapterFailure("invalid function request")
      }
      calls.push({
        name,
        arguments: @json.parse(arguments, reject_duplicate_keys=true),
        result: null,
        failed: false,
      })
    }
  }
  if output == Json::null() && calls.is_empty() {
    raise @eval.AdapterFailure("completion has neither content nor tools")
  }
  let tokens : Int32? = match value {
    { "usage": { "total_tokens": n, .. }, .. } => {
      let count : Int32 = @json.from_json(n)
      if count < 0 {
        raise @eval.AdapterFailure("negative token usage")
      }
      Some(count)
    }
    _ => None
  }
  let model = match value {
    { "model": String(m), .. } => m
    _ => "unreported"
  }
  {
    output,
    calls,
    state: {
      "provider_model": Json::string(model),
      "tool_calls_are_requests": true,
    },
    elapsed_ms,
    tokens,
  }
}

///|
pub impl AsyncAgent for ChatAgent with fn respond(self, input, history) {
  let start = @async.now()
  let response = post_json_bounded(
    self.endpoint,
    self.request(input, history),
    bearer=self.key,
    timeout_ms=self.timeout_ms,
    allow_loopback=self.allow_loopback,
  )
  decode_completion(response, elapsed_ms=(@async.now() - start).to_int())
}
