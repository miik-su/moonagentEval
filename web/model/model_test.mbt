///|
test "dashboard accepts public projections rejects baseline and filters safely" {
  let c = @eval.EvalCase::new("<script>", null, true)
  let d : @eval.Dataset = { id: "d", version: "1", cases: [c], }
  let results = @eval.run(d, _ => @eval.MockAgent::new([@eval.TimedOut]))
  let rows = @model.read_report(@eval.json_report(results))
  assert_eq(rows[0].id, "<script>")
  assert_eq(@model.select_rows(rows, "SCRIPT", "Timeout").length(), 1)
  assert_true(
    try {
      @model.read_report(@eval.encode_baseline(@eval.baseline(d, results)))
      |> ignore
      false
    } catch {
      _ => true
    },
  )
}
