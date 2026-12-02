///|
fn call_matches(expected : ExpectedCall, actual : ToolCall) -> Bool {
  expected.name == actual.name &&
  expected.arguments == actual.arguments &&
  !actual.failed
}

///|
/// Dynamic programming avoids greedy ambiguity when optional and required calls overlap.
fn ordered_match(
  expected : Array[ExpectedCall],
  actual : Array[ToolCall],
  mode : MatchMode,
) -> Bool {
  let mut reachable = Array::make(actual.length() + 1, false)
  reachable[0] = true
  for e in expected {
    if mode == Subsequence {
      for j in 1..<=actual.length() {
        reachable[j] = reachable[j] || reachable[j - 1]
      }
    }
    let next = Array::make(actual.length() + 1, false)
    for j in 0..<=actual.length() {
      if reachable[j] {
        if e.optional {
          next[j] = true
        }
        if j < actual.length() && call_matches(e, actual[j]) {
          next[j + 1] = true
        }
      }
    }
    reachable = next
  }
  if mode == Subsequence {
    reachable.iter().any(x => x)
  } else {
    reachable[actual.length()]
  }
}

///|
/// Checks count multiplicities; a single actual invocation cannot satisfy two expectations.
/// Argument accuracy uses top-level expected fields, or one check for a scalar/empty object.
pub fn check_tools(
  expected : Array[ExpectedCall],
  actual : Array[ToolCall],
  mode : MatchMode,
) -> Array[Check] {
  if expected.length() > 1024 || actual.length() > 1024 {
    return [
      {
        category: "constraint",
        message: "tool comparison exceeds 1024 calls",
        passed: false,
      },
    ]
  }
  let checks : Array[Check] = []
  let used = Array::make(actual.length(), false)
  // Required expectations receive matches before optional expectations.
  for optional in [false, true] {
    for i, e in expected {
      if e.optional != optional {
        continue
      }
      let mut chosen : Int32? = None
      for j, a in actual {
        if !used[j] && call_matches(e, a) {
          chosen = Some(j)
          break
        }
      }
      if chosen is None {
        for j, a in actual {
          if !used[j] && e.name == a.name {
            chosen = Some(j)
            break
          }
        }
      }
      if optional && chosen is None {
        continue
      }
      checks.push({
        category: "tool",
        message: "expected call \{i + 1}: \{e.name}",
        passed: match chosen {
          Some(j) => call_matches(e, actual[j])
          None => false
        },
      })
      let args = match chosen {
        Some(j) => {
          used[j] = true
          checks.push({
            category: "constraint",
            message: "tool \{e.name} exact arguments and completion",
            passed: call_matches(e, actual[j]),
          })
          Some(actual[j].arguments)
        }
        None => None
      }
      match e.arguments {
        Object(fields) if !fields.is_empty() =>
          for key, value in fields {
            let passed = match args {
              Some(Object(a)) => a.get(key) == Some(value)
              _ => false
            }
            checks.push({
              category: "argument",
              message: "\{e.name} argument \{key}",
              passed,
            })
          }
        _ =>
          checks.push({
            category: "argument",
            message: "\{e.name} arguments",
            passed: args == Some(e.arguments),
          })
      }
    }
  }
  let matched = if mode == Unordered {
    used.iter().all(x => x) && checks.iter().all(c => c.passed)
  } else {
    ordered_match(expected, actual, mode)
  }
  checks.push({
    category: "constraint",
    message: "tool sequence and exact arguments (\{Repr(mode)})",
    passed: matched,
  })
  checks
}
