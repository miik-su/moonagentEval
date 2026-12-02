///|
test "assertion typed equality fields composites and boundaries" {
  assert_true(@moonagent_eval.Equals(true).evaluate(true))
  assert_false(@moonagent_eval.Equals(1).evaluate("1"))
  assert_true(@moonagent_eval.Range(1, 2).evaluate(2))
  assert_false(@moonagent_eval.Range(1, 2).evaluate(3))
  assert_true(@moonagent_eval.Contains("").evaluate(""))
  assert_false(@moonagent_eval.Contains("x").evaluate(false))
  assert_true(@moonagent_eval.Field(["a.b"], 2).evaluate({ "a.b": 2 }))
  assert_false(@moonagent_eval.Field(["missing"], null).evaluate({ "a": null }))
  assert_true(
    @moonagent_eval.All([
      @moonagent_eval.Range(0, 3),
      @moonagent_eval.Not(@moonagent_eval.Equals(0)),
    ]).evaluate(2),
  )
  assert_false(@moonagent_eval.Any([]).evaluate(true))
  assert_false(@moonagent_eval.All([]).evaluate(true))
  assert_true(
    try {
      @moonagent_eval.parse_rule({ "type": "range", "min": 3, "max": 1 })
      |> ignore
      false
    } catch {
      _ => true
    },
  )
}
