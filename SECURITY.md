# Security

Report a vulnerability through the repository's private security reporting feature if available; otherwise contact the repository owner through an existing private channel. Public issues should contain only non-sensitive reproductions. No email address or response-time guarantee is invented here.

Treat datasets, baselines and recordings as data, never code. The CLI performs no shell execution from recorded tool calls. Keep `--root` in a directory controlled by the invoking user. Names reject separators, traversal, alternate streams and control characters; reads resolve symlinks, reject escapes/nonregular files and enforce byte budgets. Writes exclusively create new files. These checks do not protect against concurrent hostile filesystem mutation.

Default report exporters hide payload string values and raw expectations/errors. Baselines intentionally retain raw values for exact regression checks; store them outside public source control. Avoid secrets in IDs, object keys and custom categories. No real credentials or user data are present in the bundled fixtures.

Agent code, custom scorers and adapter I/O execute in the caller's trust boundary. Whitelist/elapsed-time checks validate recorded behavior and do not enforce external execution permissions or forcibly stop blocking code. See [limitations](LIMITATIONS.md).

The P2 async runtime cancels cooperative I/O only. Live credentials come from explicitly named environment variables and are sent only to the explicitly configured endpoint; they are never serialized in request bodies or reports. HTTP requests have deadlines/body caps and do not automatically redirect/retry. Workers bind loopback, require bearer tokens and need HTTPS reverse-proxy termination for remote use. Only assigned case data is sent to each worker; transport responses and private baselines contain raw observations. Use trusted workers. Local replay of passing results checks consistency, not authenticity of external actions.

Judges are subjective and potentially susceptible to prompt injection. Their evidence remains separate and cannot override core failure statuses. Browser imports use local file APIs and DOM text insertion; private baselines are rejected. Default CLI exports redact plugin/judge free-form reasons. Never put credentials in IDs, JSON keys or category labels.
