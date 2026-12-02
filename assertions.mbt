///|
/// Evaluation is type-sensitive: numeric 1 does not equal the string "1".
pub fn Rule::evaluate(self : Rule, value : Json, depth~ : Int32 = 0) -> Bool {
  valid_rule(self, depth) && self.evaluate_rule(value)
}

///|
fn valid_rule(rule : Rule, depth : Int32) -> Bool {
  if depth > 16 || depth < 0 {
    return false
  }
  match rule {
    All(rules) | Any(rules) =>
      !rules.is_empty() && rules.iter().all(r => valid_rule(r, depth + 1))
    Not(rule) => valid_rule(rule, depth + 1)
    Range(lo, hi) => lo <= hi
    _ => true
  }
}

///|
fn Rule::evaluate_rule(self : Rule, value : Json) -> Bool {
  match self {
    Equals(expected) => value == expected
    Contains(part) =>
      match value {
        String(s) => s.contains(part)
        _ => false
      }
    Range(lo, hi) =>
      match value {
        Number(n, ..) => lo <= n && n <= hi
        _ => false
      }
    Field(path, expected) => {
      let mut cursor = value
      for key in path {
        guard cursor is Object(fields) && fields.get(key) is Some(next) else {
          return false
        }
        cursor = next
      }
      cursor == expected
    }
    All(rules) =>
      !rules.is_empty() && rules.iter().all(r => r.evaluate_rule(value))
    Any(rules) => rules.iter().any(r => r.evaluate_rule(value))
    Not(rule) => !rule.evaluate_rule(value)
  }
}

///|
/// Returns a diagnostic per assertion, preserving its ordinal in the case.
pub fn check_assertions(rules : Array[Rule], output : Json) -> Array[Check] {
  rules.mapi((i, r) => {
    category: "assertion",
    message: "assertion \{i + 1}: \{Repr(r)}",
    passed: r.evaluate(output),
  })
}
