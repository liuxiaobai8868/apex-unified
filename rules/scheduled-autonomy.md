---
description: "Scheduled Autonomy: /loop + Desktop + Cloud 三级调度、自愈模式。"
alwaysApply: false
---

# Scheduled Autonomy 定时自治

## 三种调度

| 系统 | 持久化 | 最小间隔 | 适用 |
|------|--------|---------|------|
| /loop | 否（关闭清除） | 1 分钟 | 会话内轮询 |
| Desktop | 是（重启存活） | 1 分钟 | 本地自动化 |
| Cloud /schedule | 是（24/7） | 1 小时 | 关键业务 |

## 推荐定时化流程

| 流程 | 频率 | 模式 |
|------|------|------|
| /canary 部署监控 | 部署后 5min→1h | /loop |
| /reflect 自动学习 | 每日 18:00 | Desktop |
| /security-scan | 每周一 09:00 | Desktop/Cloud |
| Observability 日报 | 每日 09:00 | Desktop |

## 安全约束

- 最大并发：50 任务/会话
- recurring 任务 7 天自动过期
- 定时任务用 Sonnet + effort low

## 反模式

- 一次性任务 → 用 /batch 不用 /loop
- 关键任务 → 用 Cloud 不用 /loop
- 无退出条件 → 必须定义成功标准 + 最大运行时间
