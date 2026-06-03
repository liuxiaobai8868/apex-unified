---
description: "Cost Control: 模型定价、Effort-Cost 映射、Agent Teams 成本模型、六大优化。"
alwaysApply: false
---

# Cost Control 成本防护

## 模型成本

| 模型 | Input $/MTok | Output $/MTok | 适用 |
|------|-------------|---------------|------|
| Haiku 4.5 | $0.80 | $4.00 | Hook prompt |
| Sonnet 4.6 | $3.00 | $15.00 | 日常编码 |
| Opus 4.6 | $15.00 | $75.00 | 规划/架构 |
| opusplan | 混合 | 混合 | 最佳性价比 -40% |

## Effort-Cost

| Effort | 成本倍数 | 适用 |
|--------|---------|------|
| low | 0.4x | 文件操作、格式化 |
| medium | 1.0x（基准） | 日常编码（默认） |
| high | 1.5x | 架构决策、代码审查 |
| max | 2.0x+ | 超复杂推理（<5% 任务） |

## Agent Teams 决策

- 子任务 < 3 → 子代理（1.1x），不启动 Teams
- 子任务 3-5 + 预算 > 10Kt → Agent Teams（3-4x）
- 批量 > 30 文件 → /batch（0.9-1.1x）

## 降级链

1. 降 effort（high → medium → low）
2. 切模型（Opus → Sonnet）
3. 减 teammates
4. /compact
5. /clear（极端）

## 六大优化（ROI 排序）

1. opusplan 混合 → -40%
2. Prompt caching → 读取 -90%
3. /compact → 后续 -30%
4. Effort medium 默认 → -30%
5. MCP 精简 → 启动 -60K tokens
6. 子代理替代 Teams → -90%
