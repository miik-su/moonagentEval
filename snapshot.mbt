///|
/// JSON objects and arrays are mutable; observations must own historical snapshots.
fn snapshot_json(value : Json) -> Json {
  match value {
    Object(fields) => {
      let copy : Map[String, Json] = Map([])
      for key, child in fields {
        copy[key] = snapshot_json(child)
      }
      Json::object(copy)
    }
    Array(values) => Json::array(values.map(snapshot_json))
    _ => value
  }
}

///|
fn snapshot_observation(value : Observation) -> Observation {
  {
    ..value,
    output: snapshot_json(value.output),
    state: snapshot_json(value.state),
    calls: value.calls.map(c => {
      ..c,
      arguments: snapshot_json(c.arguments),
      result: snapshot_json(c.result),
    }),
  }
}
