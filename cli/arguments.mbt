///|
priv suberror Usage {
  Usage(String)
}

///|
fn parse_args(
  args : Array[String],
) -> (String, Map[String, String]) raise Usage {
  guard args.get(0) is Some(command) &&
    ["run", "validate", "compare", "report"].contains(command) else {
    raise Usage("expected run, validate, compare or report")
  }
  let options : Map[String, String] = Map([])
  let allowed = match command {
    "run" =>
      [
        "--root", "--dataset", "--recordings", "--dataset-id", "--dataset-version",
        "--limits", "--repeat", "--format", "--output", "--baseline", "--save-baseline",
      ]
    "validate" => ["--root", "--dataset", "--dataset-id", "--dataset-version"]
    "compare" => ["--root", "--baseline", "--current", "--output"]
    _ => ["--root", "--baseline", "--format", "--output"]
  }
  for i = 1; i < args.length(); i = i + 2 {
    let key = args[i]
    if !allowed.contains(key) || options.contains(key) {
      raise Usage("unknown or duplicate option: \{key}")
    }
    guard args.get(i + 1) is Some(value) && !value.has_prefix("--") else {
      raise Usage("option requires a value: \{key}")
    }
    options[key] = value
  }
  (command, options)
}

///|
/// File options are basenames within --root, preventing lexical traversal on all platforms.
fn safe_name(name : String) -> Unit raise Usage {
  if name.is_empty() || name == "." || name == ".." || name.length() > 200 {
    raise Usage("invalid file name")
  }
  for c in name {
    if !((c >= 'a' && c <= 'z') ||
      (c >= 'A' && c <= 'Z') ||
      (c >= '0' && c <= '9') ||
      c == '.' ||
      c == '_' ||
      c == '-') {
      raise Usage(
        "file names may contain only ASCII letters, digits, dot, underscore and dash",
      )
    }
  }
}

///|
fn need(options : Map[String, String], key : String) -> String raise Usage {
  match options.get(key) {
    Some(v) => v
    None => raise Usage("required option: \{key}")
  }
}
