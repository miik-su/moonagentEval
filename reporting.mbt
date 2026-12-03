///|
/// Safe report projection omits raw assertions, adapter errors and observations.
pub fn json_report(results : Array[CaseResult]) -> String {
  let rows = results.map(r => {
    "case_id": @json.to_json(r.case_id),
    "repetition": @json.to_json(r.repetition),
    "status": @json.to_json(r.status),
    "score": match r.score() {
      Some(value) => Json::number(value)
      None => Json::null()
    },
    "elapsed_ms": @json.to_json(r.elapsed_ms),
    "checks": @json.to_json(
      r.checks.mapi((i, c) => (i + 1, c.category, c.passed)),
    ),
    "trace": @json.to_json(
      r.trace.map(e => { ..e, payload: redact(e.payload), }),
    ),
  })
  let report : Json = {
    "schema": 1,
    "metrics": @json.to_json(summarize(results)),
    "results": @json.to_json(rows),
  }
  report.stringify(indent=2)
}

///|
fn xml_escape(value : String) -> String {
  let out = StringBuilder()
  for c in value {
    match c {
      '&' => out.write_string("&amp;")
      '<' => out.write_string("&lt;")
      '>' => out.write_string("&gt;")
      '"' => out.write_string("&quot;")
      '\'' => out.write_string("&apos;")
      _ =>
        if c >= ' ' || c == '\n' || c == '\t' || c == '\r' {
          out.write_char(c)
        }
    }
  }
  out.to_string()
}

///|
fn markdown_escape(value : String) -> String {
  let out = StringBuilder()
  for c in value {
    match c {
      '|' => out.write_string("&#124;")
      '\n' | '\r' => out.write_string(" ")
      '<' => out.write_string("&lt;")
      '>' => out.write_string("&gt;")
      '&' => out.write_string("&amp;")
      '\\' | '`' | '*' | '_' | '[' | ']' => {
        out.write_char('\\')
        out.write_char(c)
      }
      _ => out.write_char(c)
    }
  }
  out.to_string()
}

///|
pub fn markdown_report(results : Array[CaseResult]) -> String {
  let m = summarize(results)
  let out = StringBuilder()
  out <+
    "# MoonAgentEval\n\nPassed: \{m.passed}/\{m.total}; failed: \{m.failed}; errors: \{m.errors}; timeouts: \{m.timeouts}; skipped: \{m.skipped}.\n\n"
  out <+
    "| Case | Repeat | Status | Elapsed ms | Failed checks |\n|---|---:|---|---:|---|\n"
  for r in results {
    let failures = r.checks
      .iter()
      .filter(c => !c.passed)
      .map(c => markdown_escape(c.category))
      .join(", ")
    out <+
      "| \{markdown_escape(r.case_id)} | \{r.repetition} | \{Repr(r.status)} | \{r.elapsed_ms} | \{failures} |\n"
  }
  out <+
    "\nSuccess includes errors, timeouts and skips in its denominator. Missing telemetry is not estimated. See JSON for detailed metric numerators and denominators.\n"
  out.to_string()
}

///|
/// Execution errors/timeouts are JUnit errors; assertion failures are JUnit failures.
pub fn junit_report(results : Array[CaseResult]) -> String {
  let m = summarize(results)
  let out = StringBuilder()
  out <+
    "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<testsuite name=\"MoonAgentEval\" tests=\"\{m.total}\" failures=\"\{m.failed}\" errors=\"\{m.errors + m.timeouts}\" skipped=\"\{m.skipped}\">\n"
  for r in results {
    out <+
      "  <testcase name=\"\{xml_escape(r.case_id)}#\{r.repetition}\" time=\"\{r.elapsed_ms.to_double() / 1000.0}\">"
    match r.status {
      Passed => ()
      Skipped => out <+ "<skipped/>"
      Failed => out <+ "<failure message=\"evaluation checks failed\"/>"
      Timeout => out <+ "<error type=\"timeout\" message=\"adapter timeout\"/>"
      _ => out <+ "<error type=\"execution\" message=\"execution failed\"/>"
    }
    out <+ "</testcase>\n"
  }
  out <+ "</testsuite>\n"
  out.to_string()
}
