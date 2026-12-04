# Model usage

Default replay and both smoke scripts need no external model service. Source 0.2.0 optionally calls configured HTTPS Chat Completions endpoints via live/model-worker/judge commands. Those explicit workflows transmit case data and can incur provider costs; keys are read only from named environment variables. No unrelated stored credential is discovered or automatically used. Provider/model/dataset terms remain separate.

The non-streaming transport records provider-reported model/token usage, measures duration and enforces HTTP deadlines/body bounds. Provider compatibility beyond the documented subset is not assumed. Judges carry rubric/model identities and remain subjective. Actual local HTTP contract servers validate integration; no paid-provider benchmark is claimed. See docs/LIVE.md and docs/P2-USAGE.md.
