///|
/// Each case/repetition receives a fresh session from the factory passed to run.
/// Adapters must enforce their own wall-clock cancellation and return relative elapsed time.
pub(open) trait AgentAdapter {
  fn respond(Self, Json, Array[Json]) -> Observation raise
}

///|
#derive(Debug, Eq)
pub(all) enum MockStep {
  Reply(Observation)
  Fail(String)
  TimedOut
  Limited
  EchoHistory
}

///|
pub struct MockAgent {
  steps : Array[MockStep]
  mut cursor : Int32
}

///|
pub fn MockAgent::new(steps : Array[MockStep]) -> MockAgent {
  { steps: steps.copy(), cursor: 0, }
}

///|
pub impl AgentAdapter for MockAgent with fn respond(self, input, history) {
  let step = self.steps.get(self.cursor)
  self.cursor += 1
  match step {
    Some(Reply(reply)) => reply
    Some(Fail(message)) => raise AdapterFailure(message)
    Some(TimedOut) => raise AdapterTimeout
    Some(Limited) => raise ResourceLimit
    Some(EchoHistory) =>
      {
        output: Json::array(history.copy()),
        calls: [],
        state: input,
        elapsed_ms: 0,
        tokens: None,
      }
    None => raise AdapterFailure("mock script exhausted")
  }
}

///|
/// Named deterministic tools never execute commands or access the network.
#derive(Debug, Eq)
pub(all) struct MockTool {
  name : String
  result : Json
  failed : Bool
}

///|
pub fn MockTool::invoke(self : MockTool, arguments : Json) -> ToolCall {
  { name: self.name, arguments, result: self.result, failed: self.failed, }
}

///|
/// External recordings use one JSON array of steps per case id.
/// Missing scripts are execution errors, never automatically filled with expected answers.
pub fn parse_recordings(
  source : String,
) -> Map[String, Array[MockStep]] raise EvalError {
  if source.length() > 8388608 {
    raise Invalid("recordings exceed budget")
  }
  let root = object(@json.parse(source, reject_duplicate_keys=true)) catch {
    _ => raise Invalid("invalid recordings object")
  }
  let recordings : Map[String, Array[MockStep]] = Map([])
  for id, steps in root {
    let script : Array[MockStep] = []
    for step in array_value(steps) {
      let f = object(step)
      keys(f, ["reply", "error", "timeout", "echo_history"])
      if f.length() != 1 {
        raise Invalid("recording step requires exactly one action")
      }
      match f {
        { "reply": value, .. } => {
          let fields = object(value).copy()
          keys(fields, ["output", "calls", "state", "elapsed_ms", "tokens"])
          // Derived optional record fields use omission for None; accept JSON null too.
          if fields.get("tokens") is Some(Null) {
            fields.remove("tokens") |> ignore
          }
          let reply : Observation = @json.from_json(Json::object(fields)) catch {
            e => raise Invalid("invalid recorded observation for \{id}: \{e}")
          }
          script.push(Reply(reply))
        }
        { "error": String(message), .. } => script.push(Fail(message))
        { "timeout": True, .. } => script.push(TimedOut)
        { "echo_history": True, .. } => script.push(EchoHistory)
        _ => raise Invalid("unknown recording action for \{id}")
      }
    }
    recordings[id] = script
  }
  recordings
}
