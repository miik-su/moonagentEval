///|
/// Unweighted diagnostic score in [0, 1]; skipped cases have no score.
/// Execution errors and timeouts score zero even if earlier checks passed.
pub fn CaseResult::score(result : CaseResult) -> Double? {
  match result.status {
    Skipped | Pending | Running => None
    ExecutionError | Timeout => Some(0.0)
    Passed | Failed => {
      if result.checks.is_empty() {
        return Some(if result.status == Passed { 1.0 } else { 0.0 })
      }
      let passed = result.checks.iter().count_if(c => c.passed)
      Some(passed.to_double() / result.checks.length().to_double())
    }
  }
}
