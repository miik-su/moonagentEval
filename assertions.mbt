///|
/// Evaluation is type-sensitive: numeric 1 does not equal the string "1".
pub fn Rule::evaluate(self : Rule, value : Json, depth~ : Int32 = 0) -> Bool {
  if depth > 16 {
    return false
  }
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
      !rules.is_empty() &&
      rules.iter().all(r => r.evaluate(value, depth=depth + 1))
    Any(rules) => rules.iter().any(r => r.evaluate(value, depth=depth + 1))
    Not(rule) => !rule.evaluate(value, depth=depth + 1)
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
