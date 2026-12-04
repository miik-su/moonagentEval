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

## Versioned scoring without replacing objective status

```mbt check
///|
test "versioned scoring walkthrough" {
  let c = @moonagent_eval.EvalCase::new("scored", "ping", "pong")
  let dataset : @moonagent_eval.Dataset = {
    id: "scoring",
    version: "1",
    cases: [c],
  }
  let observation : @moonagent_eval.Observation = {
    output: "pong",
    calls: [],
    state: null,
    elapsed_ms: 1,
    tokens: None,
  }
  let result = @moonagent_eval.run(dataset, _ => {
      @moonagent_eval.MockAgent::new([@moonagent_eval.Reply(observation)])
    })[0]
  let registry = @moonagent_eval.parse_scorers(
    (
      #|[{"name":"exact","version":"1","target":"output","rule":{"type":"equals","value":"pong"}}]
    ),
  )
  let evidence = registry.evaluate(c, result)
  assert_eq(evidence.weighted_score, Some(1.0))
  assert_true(evidence.objective_passed)
}
```
