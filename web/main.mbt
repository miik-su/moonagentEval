///|
fn render(rows : Array[@model.Row]) -> Unit {
  let visible = @model.select_rows(rows, value("search"), value("status"))
  let passed = visible.iter().count_if(r => r.status == "Passed")
  let failures = visible
    .iter()
    .count_if(r => r.status != "Passed" && r.status != "Skipped")
  text("total", "\{visible.length()}")
  text("passed", "\{passed}")
  text("failures", "\{failures}")
  let latencies = visible
    .filter(r => r.status == "Passed" || r.status == "Failed")
    .map(r => r.elapsed)
  latencies.sort()
  let n = latencies.length()
  text(
    "p95",
    if n == 0 {
      "N/A"
    } else {
      "\{latencies[(n * 95 + 99) / 100 - 1]} ms"
    },
  )
  clear("rows")
  for i, r in visible {
    row(r.id, r.status, r.repetition, r.elapsed, i, index => {
      let r = visible[index]
      text("detail-title", r.id + " / " + r.status)
      text("detail", r.trace.stringify(indent=2))
    })
  }
  clear("histogram")
  let bounds = [10, 50, 100, 500, 1000]
  let labels = [
    "0-10 ms", "11-50 ms", "51-100 ms", "101-500 ms", "501-1000 ms", ">1000 ms",
  ]
  let counts = Array::make(6, 0)
  for latency in latencies {
    let mut bucket = 5
    for i, bound in bounds {
      if latency <= bound {
        bucket = i
        break
      }
    }
    counts[bucket] += 1
  }
  for i, count in counts {
    bar(
      labels[i],
      count,
      if n == 0 {
        0.0
      } else {
        count.to_double() * 100.0 / n.to_double()
      },
    )
  }
  text(
    "empty",
    if visible.is_empty() {
      "No cases match these filters."
    } else {
      ""
    },
  )
}

///|
fn main {
  let mut rows = @model.demo_rows()
  text(
    "source", "Synthetic demo / import a public JSON report to explore your own run",
  )
  on_input("search", () => render(rows))
  on_input("status", () => render(rows))
  on_click("reset", () => {
    rows = @model.demo_rows()
    text("source", "Synthetic demo")
    render(rows)
  })
  file_input(
    source => {
      try {
        let imported = @model.read_report(source)
        rows = imported
        text("source", "Imported local report / data stays in this browser")
        text("error", "")
        text("detail", "Select Inspect on a case to view its redacted trace.")
        render(rows)
      } catch {
        _ =>
          text(
            "error", "Invalid public report. Expected schema 1; private baselines are not accepted.",
          )
      }
    },
    () => text("error", "Cannot read file or file exceeds 16 MiB."),
  )
  render(rows)
}
