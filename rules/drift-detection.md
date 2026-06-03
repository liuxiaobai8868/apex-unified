---
description: "Drift Detection: 四种漂移、三层检测、双通道评分、五种纠正。"
alwaysApply: false
---

# Drift Detection 漂移检测

## 四种漂移

| 类型 | 检测方法 |
|------|---------|
| Scope Creep | 确定性：PreToolUse 路径白名单 |
| Objective Misalignment | 语义：LLM 评估行为-目标一致性 |
| Efficiency Drift | 统计：读写比、token/产出比 |
| Error Spirals | 确定性：错误计数 + 窗口分析 |

## 三层检测

1. **确定性**（0t, 99%）：PreToolUse 危险命令、Stop 反合理化
2. **语义**（~500t/次, 85-90%）：每 10 轮 LLM 评估目标一致性
3. **统计**（0t, ~80%）：滑动窗口 20 轮——读写比、错误率、token 燃烧率

## 漂移评分（0-100）

- **≥70 ok**：继续执行
- **30-69 warning**：注入纠正提示 + 启用 sequential-thinking
- **<30 critical**：自动暂停 + 上报用户

## 自动响应

| 信号 | 条件 | 响应 |
|------|------|------|
| 重复错误 | 同类 ≥3 次 | exit 2 软暂停 |
| 效率漂移 | 20 轮 ≥80% 读取, 0 写入 | 提示产出结果 |
| 成本异常 | token > 85% 预算 | 降 effort |
| 目标偏离 | 评分 < 30 | 硬暂停 + 上报 |

## 降级

三层 → 仅启发式 → 仅确定性 → v7 原有机制（Stop + 3 轮上限）。
