---
description: "Observability: OTel 三层可观测性 + Hook 追踪 + Agent Teams 全链路。"
alwaysApply: false
---

# Observability 可观测性

## 三层方案

| 层级 | 方案 | 成本 | 适用 |
|------|------|------|------|
| L0 | `~/.claude/logs/*.jsonl` + hook 异步日志 | 0 | 个人调试 |
| L1 | `CLAUDE_CODE_ENABLE_TELEMETRY=1` → Grafana/Prometheus | 0（自托管） | 小团队 |
| L2 | Datadog AI Agents Console / Langfuse | $$ | 企业 |

## OTel 环境变量

```bash
export CLAUDE_CODE_ENABLE_TELEMETRY=1
export OTEL_METRICS_EXPORTER=console       # console | otlp | prometheus
export OTEL_LOGS_EXPORTER=console          # console | otlp
# 隐私：默认关闭
# export OTEL_LOG_USER_PROMPTS=1
# export OTEL_LOG_TOOL_DETAILS=1
```

## 核心指标

`claude_code.cost.usage`(USD) · `claude_code.token.usage`(按 model/type) · `claude_code.active_time.total`(秒) · `claude_code.session.count` · `claude_code.lines_of_code.count`

## Agent Teams 追踪

SubagentStart hook 注入 parent_session + workflow_id → SubagentStop hook 聚合结果 → 全链路 trace。

## 降级

OTel 不可用 → hook 异步 JSONL → `pending_traces.jsonl` → console 输出。
