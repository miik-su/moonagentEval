# Security

Report a vulnerability through the repository's private security reporting feature if available; otherwise contact the repository owner through an existing private channel. Public issues should contain only non-sensitive reproductions. No email address or response-time guarantee is invented here.

Treat datasets, baselines and recordings as data, never code. The CLI performs no shell execution from recorded tool calls. Keep `--root` in a directory controlled by the invoking user. Names reject separators, traversal, alternate streams and control characters; reads resolve symlinks, reject escapes/nonregular files and enforce byte budgets. Writes exclusively create new files. These checks do not protect against concurrent hostile filesystem mutation.

Default report exporters hide payload string values and raw expectations/errors. Baselines intentionally retain raw values for exact regression checks; store them outside public source control. Avoid secrets in IDs, object keys and custom categories. No real credentials or user data are present in the bundled fixtures.

Agent code, custom scorers and adapter I/O execute in the caller's trust boundary. Whitelist/elapsed-time checks validate recorded behavior and do not enforce external execution permissions or forcibly stop blocking code. See [limitations](LIMITATIONS.md).
