///|
#derive(Debug, Eq, ToJson)
pub(all) struct Dataset {
  id : String
  version : String
  cases : Array[EvalCase]
}

///|
fn object(value : Json) -> Map[String, Json] raise EvalError {
  guard value is Object(fields) else { raise Invalid("expected object") }
  fields
}

///|
fn keys(
  fields : Map[String, Json],
  allowed : Array[String],
) -> Unit raise EvalError {
  for key, _ in fields {
    if !allowed.contains(key) {
      raise Invalid("unknown field: \{key}")
    }
  }
}

///|
fn required(fields : Map[String, Json], key : String) -> Json raise EvalError {
  match fields.get(key) {
    Some(v) => v
    None => raise Invalid("missing field: \{key}")
  }
}

///|
fn text_value(value : Json) -> String raise EvalError {
  guard value is String(s) else { raise Invalid("expected string") }
  s
}

///|
fn array_value(value : Json) -> Array[Json] raise EvalError {
  guard value is Array(a) else { raise Invalid("expected array") }
  a
}

///|
fn bool_default(
  fields : Map[String, Json],
  key : String,
) -> Bool raise EvalError {
  match fields.get(key) {
    None => false
    Some(True) => true
    Some(False) => false
    _ => raise Invalid("\{key} must be boolean")
  }
}

///|
/// Decode a rule with an explicit depth bound, including for programmatic clients.
pub fn parse_rule(value : Json, depth~ : Int32 = 0) -> Rule raise EvalError {
  if depth > 16 {
    raise Invalid("assertion nesting exceeds 16")
  }
  let f = object(value)
  let kind = text_value(required(f, "type"))
  match kind {
    "equals" => {
      keys(f, ["type", "value"])
      Equals(required(f, "value"))
    }
    "contains" => {
      keys(f, ["type", "value"])
      Contains(text_value(required(f, "value")))
    }
    "range" => {
      keys(f, ["type", "min", "max"])
      guard (required(f, "min"), required(f, "max"))
        is (Number(lo, ..), Number(hi, ..)) &&
        lo <= hi else {
        raise Invalid("range requires numeric min <= max")
      }
      Range(lo, hi)
    }
    "field" => {
      keys(f, ["type", "path", "value"])
      let path = array_value(required(f, "path")).map(x => text_value(x))
      Field(path, required(f, "value"))
    }
    "all" | "any" => {
      keys(f, ["type", "rules"])
      let children = array_value(required(f, "rules"))
      if children.is_empty() {
        raise Invalid("composite rules cannot be empty")
      }
      let rules = children.map(x => parse_rule(x, depth=depth + 1))
      if kind == "all" {
        All(rules)
      } else {
        Any(rules)
      }
    }
    "not" => {
      keys(f, ["type", "rule"])
      Not(parse_rule(required(f, "rule"), depth=depth + 1))
    }
    _ => raise Invalid("unknown assertion: \{kind}")
  }
}

///|
fn parse_case(value : Json) -> EvalCase raise EvalError {
  let f = object(value)
  keys(f, [
    "id", "input", "turns", "expected_output", "assertions", "expected_tool_calls",
    "mode", "allowed_tools", "skip",
  ])
  let id = text_value(required(f, "id"))
  if id.trim().is_empty() || id.length() > 256 {
    raise Invalid("id must contain 1..256 nonblank characters")
  }
  let input = required(f, "input")
  let rules : Array[Rule] = []
  if f.get("expected_output") is Some(v) {
    rules.push(Equals(v))
  }
  if f.get("assertions") is Some(v) {
    for rule in array_value(v) {
      rules.push(parse_rule(rule))
    }
  }
  let expected_calls : Array[ExpectedCall] = []
  if f.get("expected_tool_calls") is Some(v) {
    for call in array_value(v) {
      let c = object(call)
      keys(c, ["name", "arguments", "optional"])
      let name = text_value(required(c, "name"))
      if name.trim().is_empty() {
        raise Invalid("tool name cannot be blank")
      }
      expected_calls.push({
        name,
        arguments: required(c, "arguments"),
        optional: bool_default(c, "optional"),
      })
    }
  }
  let skip = bool_default(f, "skip")
  if !skip && rules.is_empty() && !f.contains("expected_tool_calls") {
    raise Invalid("case requires assertions or expected_tool_calls")
  }
  let mode = match f.get("mode") {
    None | Some(String("strict")) => Strict
    Some(String("subsequence")) => Subsequence
    Some(String("unordered")) => Unordered
    _ => raise Invalid("mode must be strict, subsequence or unordered")
  }
  let allowed_tools = match f.get("allowed_tools") {
    None => None
    Some(v) => Some(array_value(v).map(x => text_value(x)))
  }
  let turns = match f.get("turns") {
    None => []
    Some(v) => array_value(v)
  }
  { id, input, turns, rules, expected_calls, mode, allowed_tools, skip, }
}

///|
/// Blank lines are allowed. Errors use physical 1-based line numbers.
pub fn parse_jsonl(
  source : String,
  id~ : String = "dataset",
  version~ : String = "1",
) -> Dataset raise EvalError {
  if source.length() > 8388608 {
    raise Invalid("dataset exceeds 8 Mi UTF-16 units")
  }
  if id.trim().is_empty() || version.trim().is_empty() {
    raise Invalid("dataset identity/version cannot be blank")
  }
  let cases : Array[EvalCase] = []
  let seen : Map[String, Bool] = Map([])
  for i, line in source.split("\n").iter2() {
    if line.trim().is_empty() {
      continue
    }
    if cases.length() >= 10000 {
      raise Invalid("dataset exceeds 10000 cases")
    }
    let c = try {
      if line.length() > 1048576 {
        raise Invalid("line exceeds 1 Mi UTF-16 units")
      }
      parse_case(
        @json.parse(line, max_nesting_depth=32, reject_duplicate_keys=true),
      )
    } catch {
      e => raise Invalid("line \{i + 1}: \{e}")
    }
    if seen.contains(c.id) {
      raise Invalid("line \{i + 1}: duplicate id \{c.id}")
    }
    seen[c.id] = true
    cases.push(c)
  }
  if cases.is_empty() {
    raise Invalid("empty dataset")
  }
  { id, version, cases, }
}
