///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct Participant {
  id : String
  role : String
  allowed_tools : Array[String]
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct TeamEvent {
  sequence : Int32
  actor : String
  recipient : String?
  kind : String
  payload : Json
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct TeamSpec {
  participants : Array[Participant]
  required_handoffs : Array[(String, String)]
  final_actor : String
  max_events : Int32
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct TeamResult {
  passed : Bool
  checks : Array[Check]
  tool_calls_by_actor : Map[String, Int32]
  messages_by_actor : Map[String, Int32]
}

///|
/// Evaluate collaboration records without creating an Agent orchestration framework.
pub fn evaluate_team(
  spec : TeamSpec,
  events : Array[TeamEvent],
) -> TeamResult raise EvalError {
  if spec.participants.is_empty() ||
    spec.participants.length() > 64 ||
    spec.max_events < 1 ||
    spec.max_events > 4096 {
    raise Invalid("invalid team size/budget")
  }
  let participants : Map[String, Participant] = Map([])
  let tool_counts : Map[String, Int32] = Map([])
  let message_counts : Map[String, Int32] = Map([])
  for participant in spec.participants {
    if participant.id.trim().is_empty() ||
      participant.role.trim().is_empty() ||
      participants.contains(participant.id) {
      raise Invalid("blank/duplicate team participant")
    }
    participants[participant.id] = participant
    tool_counts[participant.id] = 0
    message_counts[participant.id] = 0
  }
  if !participants.contains(spec.final_actor) {
    raise Invalid("unknown final actor")
  }
  for (from, to) in spec.required_handoffs {
    if !participants.contains(from) || !participants.contains(to) || from == to {
      raise Invalid("invalid required handoff")
    }
  }
  let checks : Array[Check] = []
  let handoffs : Array[(String, String)] = []
  let mut final_seen = false
  checks.push({
    category: "team",
    message: "team event budget",
    passed: !events.is_empty() && events.length() <= spec.max_events,
  })
  // Never iterate beyond the accepted comparison budget.
  for i, event in events[:spec.max_events] {
    let known = participants.get(event.actor)
    checks.push({
      category: "team",
      message: "actor and contiguous event order",
      passed: known is Some(_) && event.sequence == i && !final_seen,
    })
    guard known is Some(participant) else { continue }
    match event.kind {
      "message" => {
        let valid = match event.recipient {
          Some(to) => participants.contains(to) && to != event.actor
          None => false
        }
        checks.push({
          category: "team",
          message: "valid message recipient",
          passed: valid,
        })
        if valid && event.recipient is Some(to) {
          handoffs.push((event.actor, to))
        }
        message_counts[event.actor] = message_counts[event.actor] + 1
      }
      "tool" => {
        let call : ToolCall? = Some(@json.from_json(event.payload)) catch {
          _ => None
        }
        checks.push({
          category: "team",
          message: "participant tool permissions and completion",
          passed: match call {
            Some(call) =>
              participant.allowed_tools.contains(call.name) && !call.failed
            None => false
          },
        })
        tool_counts[event.actor] = tool_counts[event.actor] + 1
      }
      "final" => {
        checks.push({
          category: "team",
          message: "designated final actor and terminal placement",
          passed: event.actor == spec.final_actor &&
          i == events.length() - 1 &&
          event.recipient is None,
        })
        final_seen = true
      }
      "error" =>
        checks.push({
          category: "team",
          message: "participant execution failure",
          passed: false,
        })
      _ =>
        checks.push({
          category: "team",
          message: "unknown team event kind",
          passed: false,
        })
    }
  }
  for edge in spec.required_handoffs {
    checks.push({
      category: "team",
      message: "required handoff \{edge.0} -> \{edge.1}",
      passed: handoffs.contains(edge),
    })
  }
  checks.push({
    category: "team",
    message: "final answer present",
    passed: final_seen,
  })
  {
    passed: checks.iter().all(c => c.passed),
    checks,
    tool_calls_by_actor: tool_counts,
    messages_by_actor: message_counts,
  }
}
