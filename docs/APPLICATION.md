# MoonAgentEval 项目申报说明

项目：MoonBit 原生 AI Agent 评估与回归测试框架。仓库：https://github.com/miik-su/moonagentEval 。源码版本：0.2.0。许可证：Apache-2.0。材料更新：2026-12-04。本材料描述已实现内容，不宣称任何赛事录取结果，也不依赖具体报名时间。[一页 PDF](../output/pdf/moonagent-eval-brief.pdf) 可供申报附录使用。

## 需求与价值

Agent 的最终文本正确不代表工具选择、参数、调用次数和执行顺序正确。MoonAgentEval 以确定性任务、结构化轨迹和兼容基线，把这些隐蔽错误转化为能定位、复现并接入 CI 的失败结果。核心评估、模拟、CLI 和自动化均用 MoonBit 实现；无需付费模型或外部服务即可演示。

## 实际成果

P0 的统一类型、JSONL、适配器、执行引擎、断言、工具行为、轨迹、模拟、错误分类、指标、报告、CLI 已有实现。P1 的多轮、白名单、预算、重复执行、基线和回归、自定义评分、JUnit、CI 也已实现。具体源码和验收命令见下面对照表。目录按 MoonBit 包模型收敛为公开库、CLI 和独立示例，未机械创建计划中的空模块。

| 计划交付 | 可核查实现 |
|---|---|
| 核心数据和测试集 | `types.mbt`, `dataset.mbt`, `dataset_test.mbt` |
| 断言和工具验证 | `assertions.mbt`, `toolcheck.mbt`, 对应关键测试 |
| 轨迹和模拟 | `trace.mbt`, `adapters.mbt`, 对应关键测试 |
| 执行、安全和多轮 | `runner.mbt`, `runner_test.mbt`, `security_test.mbt` |
| 指标和回归 | `metrics.mbt`, `regression.mbt`, 对应关键测试 |
| 报告和 CLI | `reporting.mbt`, `cli/`, `scripts/smoke.mbtx` |
| 示例及工程质量 | `examples/`, `.github/workflows/ci.yml`, LICENSE、隐私与贡献文档 |
| P2 实时与主观评分 | `runtime/chat.mbt`, `runtime/http.mbt`, `runtime/judge.mbt`, `plugins.mbt` |
| P2 团队、安全及性能 | `team.mbt`, `safety.mbt`, `performance.mbt` |
| P2 分布式与浏览器 | `runtime/distributed.mbt`, `runtime/worker.mbt`, `web/` |
| P2 命令与集成证据 | `cli/p2*.mbt`, `scripts/p2-smoke.mbtx`, `docs/P2-USAGE.md` |

## 演示及证据

运行 README 中的回放命令，3 个正常任务重复 3 次得到 9/9 通过。切换为 `regressed.json` 后，天气答案仍正确但工具参数错误、第二个任务多轮遗忘、第三个任务超时；得到 2 失败和 1 超时，基线比较识别 3 个退化。独立适配器示例验证状态保持及自定义评分。这些结果来自模拟数据，只证明框架行为，不代表模型能力。

根据本次用户要求，只进行关键测试和 CLI 冒烟，不执行全量测试，不虚报覆盖率。CI 在 Linux/Windows 执行同一关键路径。完整验证方法与远端证据入口见 TESTING.md。

P2 联测通过真实本地 HTTP 服务调用 CLI：验证模型协议、独立裁判、版本化插件、安全策略、两个远程分片、团队评估、性能失败门限和攻击集导出。浏览器验证了筛选、汇总、图表及脱敏轨迹。未使用付费服务进行模型能力基准测试；本地协议正确性不能替代真实服务兼容性与能力成绩。

## 原创性、生态边界与后续

参考 AgentEvals 的轨迹匹配概念，源代码为原创 MoonBit 实现。与 MoonHarness 的进程编排、MoonDevStack 的开发服务栈区分明确；不重复建设 LLM SDK、Agent 运行框架或 HTTP 客户端。固定边界是评估数据和行为，不执行录制中的任意命令。

本次 P2 范围已实现，具体边界见 LIMITATIONS.md。异步层可取消协作式 I/O，不能强制中断不可信 CPU 代码；模型工具请求不被伪装成已执行行为。团队模块评估协作记录；分布式提供有界 HTTP 分片，不宣称持久队列。浏览器逻辑用 MoonBit 编译，只有必要 DOM 绑定；核心、CLI、worker 和自动化均以 MoonBit 为主。Mooncakes 元数据和打包已准备，尚未发布。报名批次、团队身份和提交表单由实际申报者核对。
