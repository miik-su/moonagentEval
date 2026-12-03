# Model usage

No external model service is called by this version. The default CLI replays supplied observations, and the library accepts user-implemented adapters. External providers, SDKs, models and datasets have their own terms and are not relicensed by this project.

A future live adapter should record provider/model version, generation parameters and actual telemetry, enforce I/O deadlines, protect credentials and disclose nondeterminism. Real-model observations cannot replace deterministic checks of the evaluator. No real-model benchmark or provider compatibility claim is made by this release.
