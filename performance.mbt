///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct PerformanceReport {
  observed_cases : Int32
  failures : Int32
  latency_samples : Int32
  mean_ms : Double?
  p50_ms : Int32?
  p95_ms : Int32?
  p99_ms : Int32?
  max_ms : Int32?
  histogram : Array[Int32]
  throughput_per_second : Double?
  wall_ms : Int32?
}

///|
/// Histogram buckets: <=10, <=50, <=100, <=500, <=1000, >1000 ms.
/// A wall duration must be measured externally around the entire run, not summed latencies.
pub fn analyze_performance(
  results : Array[CaseResult],
  wall_ms? : Int32,
) -> PerformanceReport raise EvalError {
  if wall_ms is Some(ms) && ms <= 0 {
    raise Invalid("wall time must be positive when supplied")
  }
  let latencies : Array[Int32] = []
  let histogram = Array::make(6, 0)
  let mut observed = 0
  let mut failures = 0
  let mut sum = 0.0
  for result in results {
    if result.elapsed_ms < 0 {
      raise Invalid("negative performance latency")
    }
    if result.status != Skipped {
      observed += 1
    }
    if result.status == Failed ||
      result.status == ExecutionError ||
      result.status == Timeout {
      failures += 1
    }
    if (result.status == Passed || result.status == Failed) &&
      !result.observations.is_empty() {
      let latency = result.elapsed_ms
      latencies.push(latency)
      sum += latency.to_double()
      let bucket = if latency <= 10 {
        0
      } else if latency <= 50 {
        1
      } else if latency <= 100 {
        2
      } else if latency <= 500 {
        3
      } else if latency <= 1000 {
        4
      } else {
        5
      }
      histogram[bucket] += 1
    }
  }
  latencies.sort()
  let n = latencies.length()
  let quantile = fn(percent : Int32) {
    if n == 0 {
      None
    } else {
      Some(latencies[(n * percent + 99) / 100 - 1])
    }
  }
  {
    observed_cases: observed,
    failures,
    latency_samples: n,
    mean_ms: if n == 0 {
      None
    } else {
      Some(sum / n.to_double())
    },
    p50_ms: quantile(50),
    p95_ms: quantile(95),
    p99_ms: quantile(99),
    max_ms: latencies.last(),
    histogram,
    throughput_per_second: match wall_ms {
      Some(ms) => Some(observed.to_double() * 1000.0 / ms.to_double())
      None => None
    },
    wall_ms,
  }
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct PerformanceBudget {
  p95_ms : Int32?
  max_failure_rate : Double?
  min_throughput : Double?
}

///|
/// Missing required telemetry is a failed budget check, never an estimated pass.
pub fn check_performance(
  report : PerformanceReport,
  budget : PerformanceBudget,
) -> Array[Check] raise EvalError {
  let checks : Array[Check] = []
  if budget.p95_ms is Some(maximum) {
    if maximum < 0 {
      raise Invalid("negative p95 budget")
    }
    checks.push({
      category: "performance",
      message: "p95 latency budget",
      passed: match report.p95_ms {
        Some(actual) => actual <= maximum
        None => false
      },
    })
  }
  if budget.max_failure_rate is Some(maximum) {
    if !(maximum >= 0.0 && maximum <= 1.0) {
      raise Invalid("invalid failure-rate budget")
    }
    checks.push({
      category: "performance",
      message: "failure-rate budget",
      passed: report.observed_cases > 0 &&
      report.failures.to_double() / report.observed_cases.to_double() <= maximum,
    })
  }
  if budget.min_throughput is Some(minimum) {
    if !(minimum >= 0.0 && minimum <= 1000000000.0) {
      raise Invalid("invalid throughput budget")
    }
    checks.push({
      category: "performance",
      message: "throughput budget",
      passed: match report.throughput_per_second {
        Some(actual) => actual >= minimum
        None => false
      },
    })
  }
  checks
}
