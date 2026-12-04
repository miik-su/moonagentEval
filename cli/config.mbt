///|
fn config_fields(
  value : Json,
  allowed : Array[String],
) -> Map[String, Json] raise Usage {
  guard value is Object(fields) else {
    raise Usage("configuration must be an object")
  }
  for key, _ in fields {
    if !allowed.contains(key) {
      raise Usage("unknown configuration field: \{key}")
    }
  }
  fields
}

///|
fn string_field(
  fields : Map[String, Json],
  key : String,
  fallback? : String,
) -> String raise Usage {
  match fields.get(key) {
    Some(String(s)) => s
    None =>
      match fallback {
        Some(s) => s
        None => raise Usage("missing configuration field: \{key}")
      }
    _ => raise Usage("expected string configuration field: \{key}")
  }
}

///|
fn bool_field(fields : Map[String, Json], key : String) -> Bool raise Usage {
  match fields.get(key) {
    None | Some(False) => false
    Some(True) => true
    _ => raise Usage("expected boolean configuration field")
  }
}

///|
fn env_secret(name : String) -> String raise Usage {
  match @env.get_env_var(name) {
    Some(s) if !s.is_empty() => s
    _ => raise Usage("required credential environment variable is unset")
  }
}

///|
fn chat_config(value : Json) -> @runtime.ChatAgent raise {
  let f = config_fields(value, [
    "endpoint", "model", "key_env", "system", "tools", "timeout_ms", "allow_loopback",
  ])
  let endpoint = string_field(f, "endpoint")
  let model = string_field(f, "model")
  let key_name = string_field(f, "key_env", fallback="")
  let loopback = bool_field(f, "allow_loopback")
  if key_name.is_empty() && !loopback {
    raise Usage("live HTTPS configuration requires key_env")
  }
  let key = if key_name.is_empty() { "" } else { env_secret(key_name) }
  let timeout_ms : Int32 = match f.get("timeout_ms") {
    None => 30000
    Some(v) => @json.from_json(v)
  }
  let tools : Array[Json] = match f.get("tools") {
    None => []
    Some(v) => @json.from_json(v)
  }
  @runtime.ChatAgent::new(
    endpoint,
    model,
    key~,
    system=string_field(f, "system", fallback="You are a helpful assistant."),
    tools~,
    timeout_ms~,
    allow_loopback=loopback,
  )
}

///|
async fn load_json(root : String, name : String) -> Json {
  @json.parse(read_bounded(root, name), reject_duplicate_keys=true)
}

///|
async fn load_limits(
  root : String,
  options : Map[String, String],
) -> @eval.Limits {
  match options.get("--limits") {
    Some(name) => @json.from_json(load_json(root, name))
    None => @eval.Limits::default()
  }
}
