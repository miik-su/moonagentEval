# MoonAgentEval：MoonBit AI Agent 评估框架

本项目用 MoonBit 实现可复现的评估流程：JSONL 测试任务 → 离线/异步实时适配器 → 多轮记录 → 断言和工具检查 → 指标及独立评分 → 回归比较与报告。源码版本 0.2.0 已补齐本次计划的 P2 能力。

它可以发现“最终答案正确，实际工具行为错误”的问题。例如要求查询北京天气时，Agent 虽然回答北京晴天，但调用了上海天气工具，仍然会被判失败。

## 运行

安装当前 MoonBit 工具链，从仓库根目录执行：

```sh
moon check --target wasm
moon run --target wasm cli -- run --root examples/demo --dataset cases.jsonl --recordings recordings.json --repeat 3 --format markdown
moon run --target wasm examples/adapter
```

第一个示例是独立于任何模型 API 的录制回放，3 个用例重复 3 次，预期 9/9 通过。耗时来自模拟录制，不代表真实模型性能。第二个示例实现独立 MoonBit 适配器，在同一会话中保留状态并通过自定义评分器检查状态。

## 已完成的能力

- JSONL 加载、重复 ID 和未知字段校验、错误行定位、大小和嵌套限制。
- 文本包含、类型敏感的 JSON 相等、数值区间、字段路径及组合断言。
- 工具名称、完整参数、次数和顺序校验；严格、有序子序列、无序及可选调用。
- 多轮历史、每个用例/重复的新会话、模拟工具、异常和超时注入。
- 白名单、安全策略检查、输入/输出累计预算、步数和轨迹限制。
- 轨迹导入导出、默认文本值脱敏、分类指标、重复一致性。
- 私有基线保存和读取、兼容性检查、退化/恢复检测。
- CLI、三种报告、CI 退出码，以及 Linux/Windows 关键测试工作流。

CLI 返回 0 表示评估通过，1 表示评估/回归失败，2 表示调用、数据或文件错误。跳过的用例不会导致非零退出码，但仍计入成功率分母。文件参数只接受 `--root` 中的文件名；输出文件必须不存在。

## P2 已完成

- OpenAI 兼容 HTTPS 适配、实际耗时、可取消 I/O 和有界并发。
- 独立主观裁判、版本化 MoonBit 评分插件、声明式规则和加权证据。
- 多 Agent 成员归属、交接、最终答复成员和工具权限检查。
- 注入、字面值泄漏、越权、重复调用及参数边界的合成场景与检查。
- 延迟分位数、直方图、墙钟吞吐量和性能门限。
- 带鉴权、大小限制、结果校验的远程 worker；固定分片和失败隔离。
- MoonBit 编译的浏览器报告界面，本地导入、筛选、图表和轨迹查看。

```sh
moon run scripts/p2-smoke.mbtx
moon run --target wasm cli -- team --root examples/p2 --spec team.json --events team-events.json
moon run scripts/build-web.mbtx
```

P2 冒烟使用真实本地 HTTP 服务和 CLI，不调用付费模型。构建后可打开 `web/dist/index.html`。配置与 worker 示例见 [P2-USAGE.md](docs/P2-USAGE.md)。

## 验证与材料

按照本次开发要求只运行必要的关键测试，不宣称全量测试通过。命令和实测结果见 [TESTING.md](TESTING.md)。完整输入格式见 [FORMAT.md](docs/FORMAT.md)，正常与故障演示见 [examples](examples/README.md)。

[项目申报说明](docs/APPLICATION.md) 和 [演示脚本](docs/DEMO.md) 对照了实际交付。异步层能取消协作式 I/O，但不是不可信代码沙箱；模型工具请求不会自动执行；worker 默认仅监听本机，跨机器需要 HTTPS 代理。主观分数不覆盖确定性失败。Mooncakes 目前只完成发布准备，未进行付费模型基准测试。

本项目与 MoonHarness 的进程编排、MoonDevStack 的开发服务栈、LLM SDK 和 Agent 运行框架有明确边界，详见 [SCOPE.md](SCOPE.md) 和 [ARCHITECTURE.md](ARCHITECTURE.md)。
