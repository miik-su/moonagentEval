# Tested library walkthrough

```mbt check
///|
test "library walkthrough" {
  let c = @moonagent_eval.EvalCase::new("hello", "hi", "hello")
  let d : @moonagent_eval.Dataset = { id: "demo", version: "1", cases: [c], }
  let observation : @moonagent_eval.Observation = {
    output: "hello",
    calls: [],
    state: null,
    elapsed_ms: 1,
    tokens: None,
  }
  let results = @moonagent_eval.run(d, _ => {
    @moonagent_eval.MockAgent::new([@moonagent_eval.Reply(observation)])
  })
  assert_eq(results[0].status, @moonagent_eval.Passed)
}
```
