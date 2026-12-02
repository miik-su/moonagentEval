///|
test "reports escape identifiers preserve counts and omit secrets" {
  let c = @moonagent_eval.EvalCase::new(
    "x|<\"&\n", "private-input", "secret-expected",
  )
  let d : @moonagent_eval.Dataset = { id: "d", version: "1", cases: [c], }
  let reply : @moonagent_eval.Observation = {
    output: "secret-output",
    calls: [],
    state: null,
    elapsed_ms: 5,
    tokens: None,
  }
  let r = @moonagent_eval.run(d, _ => {
    @moonagent_eval.MockAgent::new([@moonagent_eval.Reply(reply)])
  })
  let json = @moonagent_eval.json_report(r)
  assert_false(json.contains("secret"))
  assert_false(json.contains("private-input"))
  assert_true(@moonagent_eval.markdown_report(r).contains("&#124;&lt;"))
  let xml = @moonagent_eval.junit_report(r)
  assert_true(xml.contains("&lt;&quot;&amp;"))
  assert_true(xml.contains("failures=\"1\""))
}
