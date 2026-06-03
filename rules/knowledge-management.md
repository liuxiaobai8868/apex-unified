---
description: "Knowledge Management: 双轨制知识库、上下文包组装、会话 SOP、信息分层。"
alwaysApply: true
---

# 知识库管理协议

## 双轨制

| 轨道 | 存储 | 读者 | Token |
|------|------|------|-------|
| Obsidian Vault | 本地 Markdown | 人类 | 无限制 |
| .claude/context/ | 项目 .claude/ | Agent | ≤500 Token/包 |

Agent 知识库只保留"AI 做决策必须知道的部分"，不是完整文档。

## 目录结构

```
Obsidian Vault/
  00-Templates/          # 会话模板
  01-Permanent/          # 架构、约定、术语（月级更新）
  02-Projects/[项目]/    # 模块说明、ADR、已解决问题
  03-Sessions/           # 会话记录
  04-Agent-Context-Packs/  # 精简版上下文包

project-root/
  CLAUDE.md              # 主入口（≤400 Token）
  .claude/
    context/
      core.md            # 永久约定
      current-task.md    # 当前任务状态
      solved-problems.md # 已解决问题速查
    templates/
      session-start.md   # 会话启动模板
      session-end.md     # 会话总结提示词
    archive/             # 历史会话摘要
```

## 上下文包组装（每次会话启动）

- 永久层：`core.md`（~100 Token）
- 项目层：相关模块（~150 Token）
- 会话层：`current-task.md`（~100 Token）
- 本次补充：目标 + 完成标准（~80 Token）
- 总计 ≤ 500 Token，超出裁剪项目层

## 会话 SOP

**启动（2 分钟）**：
1. 确认 CLAUDE.md 最新
2. 从 Obsidian 提取本次上下文包
3. 填写会话目标 + 完成标准

**进行中**：
- 每 15 轮执行 /compact（200K）或 每 30 轮（1M）
- 重要决定立刻记录，不依赖对话历史
- 同一问题出错 3 次 → 停止，分析，开新会话

**结束（3 分钟）**：
1. 解决了什么 → `solved-problems.md`
2. 新增约定 → CLAUDE.md 或 `core.md`
3. 当前状态 → `current-task.md`

## CLAUDE.md 写作原则

- 指令化（"必须""禁止"），不叙述
- ≤ 400 Token，细节放 .claude/context/
- 禁止事项要具体，避免"请注意代码质量"

## 常见问题

| 症状 | 解法 |
|------|------|
| Agent 忽略约定 | CLAUDE.md 用"禁止""必须" |
| 每次重新解释背景 | 更新 CLAUDE.md 基本信息 |
| Agent 做超范围的事 | 会话模板加"不要做什么" |
| 知识库越来越大 | 历史移入 archive/，context/ 只留当前 |
| 精准度下降 | 超 20 轮用 /compact 或开新会话 |

## 进阶：RAG

知识文件 > 200 个 + 手动维护 > 10 分钟/次 → 接入向量数据库（ChromaDB 本地 / Weaviate 团队 / Pinecone 云）。
