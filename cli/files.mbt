///|
fn portable(path : String) -> String {
  path.split("\\").join("/")
}

///|
/// Resolve symlinks, reject nonregular files, check size, then read at most the budget.
async fn read_bounded(
  root : String,
  name : String,
  budget~ : Int32 = 16777216,
) -> String {
  safe_name(name)
  let resolved = @fs.realpath(root + "/" + name)
  let canonical = portable(resolved)
  let parent = canonical.split("/").to_array()
  let _ = parent.pop()
  if parent.join("/") != portable(root) {
    raise Usage("input symlink escapes root")
  }
  let file = @fs.open(resolved, mode=ReadOnly)
  defer file.close()
  if file.kind() != @fs.Regular || file.size() > budget.to_int64() {
    raise Usage("input is not a regular file within size budget")
  }
  let content = @buffer.Buffer()
  let mut total = 0
  for ;; {
    guard file.read() is Some(chunk) else { break }
    total += chunk.length()
    if total > budget {
      raise Usage("input grew beyond budget")
    }
    content.write_bytesview(chunk)
  }
  @utf8.decode(content.to_bytes())
}

///|
/// Exclusive creation refuses to replace existing files or follow existing output symlinks.
async fn write_new(root : String, name : String, content : String) -> Unit {
  safe_name(name)
  let file = @fs.create(
    root + "/" + name,
    allow_existing=false,
    permission=0o600,
  )
  defer file.close()
  file.write(@utf8.encode(content))
}

///|
async fn emit(
  root : String,
  options : Map[String, String],
  content : String,
) -> Unit {
  match options.get("--output") {
    Some(name) => write_new(root, name, content)
    None => println(content)
  }
}
