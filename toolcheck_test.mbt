///|
test "tool modes optional ambiguity multiplicity and wrong arguments" {
  let e : @moonagent_eval.ExpectedCall = {
    name: "weather",
    arguments: { "city": "Beijing" },
    optional: false,
  }
  let a : @moonagent_eval.ToolCall = {
    name: "weather",
    arguments: { "city": "Beijing" },
    result: null,
    failed: false,
  }
  let all_pass = fn(checks : Array[@moonagent_eval.Check]) {
    checks.iter().all(c => c.passed)
  }
  assert_true(
    all_pass(
      @moonagent_eval.check_tools(
        [{ ..e, optional: true, }, e],
        [a],
        @moonagent_eval.Strict,
      ),
    ),
  )
  assert_false(
    all_pass(@moonagent_eval.check_tools([e, e], [a], @moonagent_eval.Strict)),
  )
  assert_false(
    all_pass(
      @moonagent_eval.check_tools(
        [e],
        [{ ..a, arguments: { "city": "Shanghai" }, }],
        @moonagent_eval.Strict,
      ),
    ),
  )
  let other = { ..a, name: "search", }
  assert_true(
    all_pass(
      @moonagent_eval.check_tools([e], [other, a], @moonagent_eval.Subsequence),
    ),
  )
  assert_false(
    all_pass(
      @moonagent_eval.check_tools([e], [other, a], @moonagent_eval.Strict),
    ),
  )
  let e2 = { ..e, name: "search", }
  assert_true(
    all_pass(
      @moonagent_eval.check_tools(
        [e, e2],
        [other, a],
        @moonagent_eval.Unordered,
      ),
    ),
  )
  assert_false(
    all_pass(
      @moonagent_eval.check_tools([e, e2], [other, a], @moonagent_eval.Strict),
    ),
  )
}
