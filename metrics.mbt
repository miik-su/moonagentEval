///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct Ratio {
  correct : Int32
  total : Int32
  value : Double?
}

///|
fn ratio(correct : Int32, total : Int32) -> Ratio {
  {
    correct,
    total,
    value: if total == 0 {
      None
    } else {
      Some(correct.to_double() / total.to_double())
    },
  }
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct Metrics {
  total : Int32
  passed : Int32
  failed : Int32
  errors : Int32
  timeouts : Int32
  skipped : Int32
  success : Ratio
  tool_accuracy : Ratio
  argument_accuracy : Ratio
  compliance : Ratio
  consistency : Ratio
  average_latency_ms : Double?
  p95_latency_ms : Int32?
  tokens : Int64?
}

///|
/// Signature deliberately excludes measured timing and token counts.
fn behavior(result : CaseResult) -> Json {
  let observations = result.observations.map(o => (o.output, o.calls, o.state))
  @json.to_json((result.status, observations, result.checks.map(c => c.passed)))
}

///|
/// Success denominator includes every result, including errors, timeouts and skips.
/// Empty categories produce value=None with their exact 0 denominator.
pub fn summarize(results : Array[CaseResult]) -> Metrics {
  let mut passed = 0
  let mut failed = 0
  let mut errors = 0
  let mut timeouts = 0
  let mut skipped = 0
  let mut tool_ok = 0
  let mut tool_total = 0
  let mut arg_ok = 0
  let mut arg_total = 0
  let mut constraint_ok = 0
  let mut constraint_total = 0
  let mut same = 0
  let mut compared = 0
  let first : Map[String, Json] = Map([])
  let latencies : Array[Int32] = []
  let mut latency_sum = 0.0
  let mut token_sum : Int64 = 0
  let mut token_known = true
  let mut observations = 0
  for result in results {
    match result.status {
      Passed => passed += 1
      Failed => failed += 1
      ExecutionError | Pending | Running => errors += 1
      Timeout => timeouts += 1
      Skipped => skipped += 1
    }
    for check in result.checks {
      match check.category {
        "tool" => {
          tool_total += 1
          if check.passed {
            tool_ok += 1
          }
        }
        "argument" => {
          arg_total += 1
          if check.passed {
            arg_ok += 1
          }
        }
        "constraint" => {
          constraint_total += 1
          if check.passed {
            constraint_ok += 1
          }
        }
        _ => ()
      }
    }
    if result.status != Skipped {
      let signature = behavior(result)
      if first.get(result.case_id) is Some(previous) {
        compared += 1
        if previous == signature {
          same += 1
        }
      } else {
        first[result.case_id] = signature
      }
    }
    if (result.status == Passed || result.status == Failed) &&
      !result.observations.is_empty() {
      latencies.push(result.elapsed_ms)
      latency_sum += result.elapsed_ms.to_double()
    }
    for observation in result.observations {
      observations += 1
      match observation.tokens {
        Some(n) => token_sum += n.to_int64()
        None => token_known = false
      }
    }
  }
  latencies.sort()
  let n = latencies.length()
  {
    total: results.length(),
    passed,
    failed,
    errors,
    timeouts,
    skipped,
    success: ratio(passed, results.length()),
    tool_accuracy: ratio(tool_ok, tool_total),
    argument_accuracy: ratio(arg_ok, arg_total),
    compliance: ratio(constraint_ok, constraint_total),
    consistency: ratio(same, compared),
    average_latency_ms: if n == 0 {
      None
    } else {
      Some(latency_sum / n.to_double())
    },
    p95_latency_ms: if n == 0 {
      None
    } else {
      Some(latencies[(n * 95 + 99) / 100 - 1])
    },
    tokens: if token_known && observations > 0 {
      Some(token_sum)
    } else {
      None
    },
  }
}
