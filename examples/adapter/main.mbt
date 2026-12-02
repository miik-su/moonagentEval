///|
/// A separate adapter implementation, evaluated through the same public trait.
struct RememberAgent {
  mut remembered : Json
}

///|
impl @eval.AgentAdapter for RememberAgent with fn respond(self, input, history) {
  if history.is_empty() {
    self.remembered = input
  }
  {
    output: self.remembered,
    calls: [],
    state: self.remembered,
    elapsed_ms: 0,
    tokens: None,
  }
}

///|
fn main raise {
  let c = @eval.EvalCase::new("remember", "Alice", "Alice")
  let dataset : @eval.Dataset = {
    id: "adapter-demo",
    version: "1",
    cases: [{ ..c, turns: ["recall"], }],
  }
  let results = @eval.run(dataset, _ => { remembered: null, }, scorer=(_, reply) => {
    [
      {
        category: "state",
        message: "state retained",
        passed: reply.state == "Alice",
      },
    ]
  })
  println(@eval.markdown_report(results))
}
