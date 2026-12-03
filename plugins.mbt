///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) enum ScoreKind {
  Deterministic
  Subjective
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct PluginScore {
  score : Double
  reason : String
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct ScoreEvidence {
  plugin : String
  version : String
  kind : ScoreKind
  weight : Double
  score : Double
  reason : String
  error : Bool
}

///|
pub struct Scorer {
  name : String
  version : String
  kind : ScoreKind
  weight : Double
  evaluate : (EvalCase, CaseResult) -> PluginScore raise
}

///|
/// Plugins are explicit in-process MoonBit callbacks, never downloaded executable code.
pub fn Scorer::new(
  name : String,
  version : String,
  evaluate : (EvalCase, CaseResult) -> PluginScore raise,
  kind~ : ScoreKind = Deterministic,
  weight~ : Double = 1.0,
) -> Scorer raise EvalError {
  if name.trim().is_empty() ||
    version.trim().is_empty() ||
    name.length() > 128 ||
    version.length() > 128 ||
    !(weight > 0.0 && weight <= 1000.0) {
    raise Invalid("invalid scorer identity/version/weight")
  }
  { name, version, evaluate, kind, weight, }
}

///|
pub struct ScoringRegistry {
  entries : Map[String, Scorer]
}

///|
pub fn ScoringRegistry::new() -> ScoringRegistry {
  { entries: Map([]), }
}

///|
pub fn ScoringRegistry::register(
  self : ScoringRegistry,
  scorer : Scorer,
) -> Unit raise EvalError {
  if self.entries.contains(scorer.name) || self.entries.length() >= 64 {
    raise Invalid("duplicate scorer or registry exceeds 64 entries")
  }
  self.entries[scorer.name] = scorer
}

///|
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct ScoringResult {
  case_id : String
  repetition : Int32
  objective_passed : Bool
  weighted_score : Double?
  evidence : Array[ScoreEvidence]
}

///|
/// A plugin score cannot turn a deterministic failure into a passing result.
pub fn ScoringRegistry::evaluate(
  self : ScoringRegistry,
  c : EvalCase,
  result : CaseResult,
) -> ScoringResult {
  let evidence : Array[ScoreEvidence] = []
  let mut total_weight = 0.0
  let mut sum = 0.0
  for name, plugin in self.entries {
    let e = try {
      let value = (plugin.evaluate)(c, result)
      if !(value.score >= 0.0 && value.score <= 1.0) ||
        value.reason.length() > 4096 {
        raise Invalid("invalid plugin output")
      }
      {
        plugin: name,
        version: plugin.version,
        kind: plugin.kind,
        weight: plugin.weight,
        score: value.score,
        reason: value.reason,
        error: false,
      }
    } catch {
      _ =>
        {
          plugin: name,
          version: plugin.version,
          kind: plugin.kind,
          weight: plugin.weight,
          score: 0.0,
          reason: "plugin failed; details omitted",
          error: true,
        }
    }
    evidence.push(e)
    total_weight += plugin.weight
    sum += e.score * plugin.weight
  }
  {
    case_id: result.case_id,
    repetition: result.repetition,
    objective_passed: result.status == Passed,
    weighted_score: if total_weight == 0.0 {
      None
    } else {
      Some(sum / total_weight)
    },
    evidence,
  }
}

///|
/// Declarative plugins use the existing assertion DSL and final output/state.
pub fn parse_scorers(source : String) -> ScoringRegistry raise {
  if source.length() > 1048576 {
    raise Invalid("scorer file exceeds budget")
  }
  let values = array_value(@json.parse(source, reject_duplicate_keys=true))
  let registry = ScoringRegistry::new()
  for value in values {
    let f = object(value)
    keys(f, ["name", "version", "weight", "target", "rule"])
    let name = text_value(required(f, "name"))
    let version = text_value(required(f, "version"))
    let weight : Double = match f.get("weight") {
      None => 1.0
      Some(v) => @json.from_json(v)
    }
    let target = text_value(required(f, "target"))
    if target != "output" && target != "state" {
      raise Invalid("scorer target must be output or state")
    }
    let rule = parse_rule(required(f, "rule"))
    registry.register(
      Scorer::new(
        name,
        version,
        (_, result) => {
          guard result.observations.last() is Some(observation) else {
            return { score: 0.0, reason: "no observation", }
          }
          let value = if target == "output" {
            observation.output
          } else {
            observation.state
          }
          {
            score: if rule.evaluate(value) {
              1.0
            } else {
              0.0
            },
            reason: "declarative \{target} rule",
          }
        },
        weight~,
      ),
    )
  }
  registry
}
