# 三分钟演示脚本

1. 说明痛点：最终答案相同，工具参数仍可能错误。展示 `examples/demo/cases.jsonl` 中北京天气要求。
2. 运行 README 的 repeat=3 正常回放命令，解释 9/9 是模拟集成结果，不是模型排名。
3. 按 `examples/README.md` 保存正常基线，再运行退化录制，展示 2 个失败和 1 个超时。
4. 执行 compare，展示 3 个退化 ID；解释定义和版本不一致会返回数据错误，不能混比。
5. 展示 JSON 轨迹、Markdown 汇总和 JUnit 结果。默认公开报告隐藏文本值；基线保留原值，必须私有保存。
6. 运行独立适配器示例，说明接入不同 Agent 只需实现 MoonBit trait，并通过工厂创建每个会话。
7. 展示 Actions 和连续功能提交；说明仅运行关键测试，说明沙箱、实时强制取消、P2 和未发布 Mooncakes 等边界。

运行命令见 `examples/README.md`；可自动复核的演示是 `moon run scripts/smoke.mbtx`。

## P2 演示补充

运行 `moon run scripts/p2-smoke.mbtx` 展示实时协议、独立裁判和两个远程分片的联测。强调使用本地合约服务，没有付费模型成绩。运行 `team` 命令展示成员交接与权限；运行 `attacks` 后校验生成的 4 类合成场景。构建 Web 并本地预览，展示用例筛选、延迟分布和脱敏轨迹。完整步骤见 `docs/P2-USAGE.md`，部署及能力边界见 LIMITATIONS.md。
