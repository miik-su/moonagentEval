///|
/// A terminal result never silently drops an adapter failure.
#derive(Debug, Eq, ToJson, FromJson)
pub(all) enum Status {
  Pending
  Running
  Passed
  Failed
  ExecutionError
  Timeout
  Skipped
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) enum MatchMode {
  Strict
  Subsequence
  Unordered
}

///|
/// Paths are object keys, not dotted strings (keys may contain dots).
#derive(Debug, Eq, ToJson)
pub(all) enum Rule {
  Equals(Json)
  Contains(String)
  Range(Double, Double)
  Field(Array[String], Json)
  All(Array[Rule])
  Any(Array[Rule])
  Not(Rule)
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct ToolCall {
  name : String
  arguments : Json
  result : Json
  failed : Bool
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct ExpectedCall {
  name : String
  arguments : Json
  optional : Bool
}

///|
#derive(Debug, Eq, ToJson)
pub(all) struct EvalCase {
  id : String
  input : Json
  turns : Array[Json]
  rules : Array[Rule]
  expected_calls : Array[ExpectedCall]
  mode : MatchMode
  allowed_tools : Array[String]?
  skip : Bool
}

///|
/// Elapsed time is supplied by the adapter; it is never invented by the evaluator.
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct Observation {
  output : Json
  calls : Array[ToolCall]
  state : Json
  elapsed_ms : Int32
  tokens : Int32?
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct Check {
  category : String
  message : String
  passed : Bool
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct Limits {
  max_input : Int32
  max_output : Int32
  max_steps : Int32
  max_trace : Int32
  timeout_ms : Int32
}

///|
#derive(Debug)
pub(all) suberror EvalError {
  Invalid(String)
  AdapterFailure(String)
  AdapterTimeout
  ResourceLimit
}

///|
/// Safe defaults can be replaced with a validated, positive budget.
pub fn Limits::default() -> Limits {
  {
    max_input: 65536,
    max_output: 262144,
    max_steps: 128,
    max_trace: 1024,
    timeout_ms: 30000,
  }
}

///|
pub fn Limits::validate(self : Limits) -> Unit raise EvalError {
  if self.max_input <= 0 ||
    self.max_output <= 0 ||
    self.max_steps <= 0 ||
    self.max_trace < 2 ||
    self.timeout_ms <= 0 ||
    self.max_input > 8388608 ||
    self.max_output > 8388608 ||
    self.max_steps > 1024 ||
    self.max_trace > 1024 ||
    self.timeout_ms > 86400000 {
    raise Invalid(
      "limits outside bounds: input/output 1..8388608, steps 1..1024, trace 2..1024, timeout 1..86400000",
    )
  }
}

///|
/// Construct a minimal output-equality case.
/// ```mbt check
/// test {
///   let c = @moonagent_eval.EvalCase::new("hello", "hi", "hello")
///   assert_eq(c.id, "hello")
/// }
/// ```
pub fn EvalCase::new(
  id : String,
  input : Json,
  expected : Json,
) -> EvalCase raise EvalError {
  if id.trim().is_empty() {
    raise Invalid("case id cannot be blank")
  }
  {
    id,
    input,
    turns: [],
    rules: [Equals(expected)],
    expected_calls: [],
    mode: Strict,
    allowed_tools: None,
    skip: false,
  }
}

///|
pub fn Status::can_transition(self : Status, next : Status) -> Bool {
  match (self, next) {
    (Pending, Running | Skipped) => true
    (Running, Passed | Failed | ExecutionError | Timeout) => true
    _ => false
  }
}
