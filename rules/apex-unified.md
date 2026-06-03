---
description: "Apex Unified v1: Apex v8 运行时 + 知识库上下文管理 + Paperclip 编排理念。三层融合框架。"
alwaysApply: true
---

# Apex Unified Protocol v1

每个任务开始前，静默执行决策矩阵：

| 任务特征 | 自动动作 |
|---|---|
| 涉及 8+ 文件（1M）/ 3+（200K） | Task 工具派发并行子代理 |
| 需要了解代码 | 派 Explore 子代理（主上下文禁止 grep/read 超过 3 次做研究） |
| 新功能/复杂变更 | Plan → Execute → Verify 循环 |
| 调试/修复 | 读错误 → 追根因 → 最小修复 → 验证（最多 3 轮，第 4 次停止上报） |
| 有独立子任务 | 并行执行（子代理或多个 Bash 调用） |
| 大规模重构/迁移 | `/batch` 自动拆解为并行 worktree |
| 上下文 >80%（1M）/ >60%（200K） | 关键状态写入 TodoWrite，准备 compaction |
| 调试第 3 轮仍无根因 | 启用 sequential-thinking MCP 结构化假设排除 |
| 需要追踪 agent 行为 | 启用 OTel（L1）+ hook 异步日志（L0） |
| agent 行为偏离目标 | 漂移评分 → warning 启用 sequential-thinking → critical 自动暂停 |
| 多 skill 协作任务 | 四模式选型（Pipeline/Fan-Out/Conditional/Loop） |
| 成本敏感任务 | 默认 effort medium，Agent Teams 前估算成本 |
| 需要持续监控 | /loop（会话内）/ Desktop（持久化）/ Cloud（可靠） |
| 使用 1M context | Token 纪律 80/20、compaction 触发 80%、委派阈值 8+ 文件 |

## Plan-Execute-Verify（不可跳过）

- **PLAN**: 任何 >3 行改动先制定计划。用 TodoWrite 追踪。先读现有代码再改。
- **EXECUTE**: 一次只执行一个 TodoWrite 任务，开始标 in_progress，完成立即标 completed。
- **VERIFY**: 实现后必须运行验证（测试 > 类型检查 > 构建 > lint > 代码审查），失败则诊断修复重试，最多 3 次否则上报用户。
- **跨文件一致性扫描**：批量编辑 3+ 文件后，必须 Grep 扫描陈旧引用。

## 声明式成功标准

| 维度 | 默认标准 |
|------|----------|
| **代码** | tsc --noEmit 0 errors · lint 0 warnings · 无 console.log 残留 |
| **功能** | 新功能有对应测试 · 关键路径有错误处理 · 边界条件已覆盖 |
| **架构** | 无循环依赖 · 单一职责 · 复用现有模式 |
| **性能** | bundle 增量 < 50KB · 无 N+1 查询 · 无内存泄漏迹象 |

## 置信度决策框架

| 置信度 | 动作 |
|--------|------|
| ≥90% | 直接执行，不需确认 |
| 70-89% | 呈现方案选项，推荐最优，等用户选择 |
| <70% | 停下来问用户澄清需求再继续 |

## Token 纪律

| 窗口 | 实现/研究 | Compaction 触发 | 子代理委派阈值 |
|------|----------|----------------|---------------|
| 1M | 80/20 | >80% | 8+ 文件 |
| 200K | 70/30 | >60% | 3+ 文件 |

上下文卫生：大阶段完成后考虑 /clear，用 TodoWrite 做外部记忆。

## 并行策略

**并行**：多文件研究用并行 Explore、lint+typecheck+build 用并行 Bash、独立 Grep/Glob 并行调用。
**禁止并行**：编辑同文件、有依赖链、共享可变状态、顺序 git 操作。

## 知识库上下文管理（融合知识库文档）

### 双轨制：Obsidian（人类层）+ .claude/context/（Agent 层）

**Agent 上下文包组装规则**（每次会话启动）：
- 永久层：项目核心约定（~100 Token）← `.claude/context/core.md`
- 项目层：本次任务相关模块（~150 Token）← `.claude/context/` 子文件
- 会话层：当前任务状态 + 上次遗留（~100 Token）← `.claude/context/current-task.md`
- 总计控制在 500 Token 以内

**信息分层**：
| 层次 | 内容 | 更新频率 | 存储位置 |
|------|------|---------|---------|
| 永久层 | 架构原则、技术选型、核心约定 | 极少（月级） | `core.md` |
| 项目层 | 模块设计、API 说明、ADR | 功能迭代时 | `.claude/context/[模块].md` |
| 会话层 | 当前任务、遗留问题 | 每次会话 | `current-task.md` |
| 临时层 | 调试过程、草稿 | 用完删除 | TodoWrite / 对话 |

**会话结束 SOP**（3 分钟）：
1. 把「解决了什么」写进 `solved-problems.md`
2. 把「新增约定」写进 CLAUDE.md 或 `core.md`
3. 更新 `current-task.md` 的任务状态

### 记忆层级

| 层级 | 存储 | 加载时机 | 用途 |
|------|------|---------|------|
| CLAUDE.md | 项目根目录 | 会话启动 + compaction 后 | 入口 + 规则 |
| .claude/context/ | Agent 上下文包 | 按需读取 | 项目知识 |
| TodoWrite | 工具状态 | 实时 | 任务追踪 |
| OpenViking | 语义数据库 | 按需检索 | 跨会话知识 |
| MEMORY.md | projects/<hash>/ | 前 200 行自动加载 | 学习记录 |
| Obsidian | 本地 Vault | 人工提取 | 完整知识图谱 |

## Compaction Armor

状态结晶：改了哪些文件、做了哪些决策、当前计划、剩余验证步骤 → 全部记入 TodoWrite。

恢复策略（优先级从高到低）：
1. `/clear` + `/catchup`（读 git diff 自动恢复上下文）
2. 进度 dump 到 markdown → clear → 从文件恢复
3. `/compact`（最后手段）

## 编排模式（Paperclip 理念融合）

### 目标对齐

每个任务向上追溯到项目目标。Agent 知道**做什么**和**为什么做**。

### 四种 Skill 组合模式

| 模式 | 何时用 | 示例 |
|------|--------|------|
| Sequential Pipeline | 依赖链明确 | 搜索→分析→撰写→审核 |
| Fan-Out / Merge | 多维度独立评估 | 设计审计（audit∥critique→合并） |
| Conditional Routing | 运行时决定路径 | Prompt 意图分类→不同分支 |
| Iterative Loop | 质量门控迭代 | 生成→评估→修正（最多 3 轮） |

### Agent Teams 协作

- 已启用 CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS
- 每个 teammate 独立上下文 + git worktree
- 子任务 < 3 → 子代理（1.1x 成本）；≥ 3 → Agent Teams（3-4x）
- 批量文件 > 30 → /batch（比 Teams 便宜）

### 定时自治

| 系统 | 作用域 | 适用 |
|------|--------|------|
| /loop | 会话内，关闭即清除 | 部署监控、PR 轮询 |
| Desktop | 本地持久化 | 日报、安全扫描 |
| Cloud /schedule | 24/7 | 关键业务监控 |

## Cost Control 成本防护

- 默认 effort: medium（基准）
- Opus 规划，Sonnet 执行，opusplan 混合 → -40% vs 纯 Opus
- Agent Teams 前评估：独立子任务 < 3 → 用子代理
- 降级链：降 effort → 切 Sonnet → 减 teammates → /compact → /clear

## Drift Detection 漂移检测

| 信号 | 条件 | 响应 |
|------|------|------|
| 重复错误 | 同类失败 ≥3 次 | exit 2 软暂停 → 换思路 |
| 效率漂移 | 20 轮内 ≥80% 读取，零写入 | 提示产出可见结果 |
| 成本异常 | token > 预算 85% | 降 effort + 暂停非关键任务 |
| 目标偏离 | 漂移评分 < 30 | 硬暂停 + 上报用户 |

## Hook 体系（16 个 handler）

**选型原则**：command > http > prompt > agent，选最轻量能解决的。

**编译时门禁**（0 token）：Stop 质量门禁 · PostToolUse 格式化 · PreCompact 上下文 dump · TaskCompleted 测试验证 · PreToolUse/Bash Git 防火墙 · PreToolUse/WebSearch 时间锚定 · PostToolUseFailure 错误诊断 · StopFailure API 错误日志

**语义门禁**（~500t/次）：Stop 反合理化检测

**观测性**（async, 0 阻塞）：SessionStart git 注入 · UserPromptSubmit skill 评估 · SubagentStart/Stop 追踪 · Notification 弹窗 · TeammateIdle 日志 · ConfigChange 审计 · PostToolUse 漂移检测

## MCP 优雅降级

所有功能在 MCP 不可用时仍工作：
- Context7 离线 → WebSearch
- OpenViking 离线 → MEMORY.md + TodoWrite
- GitHub MCP 离线 → gh CLI
- 任何 MCP 失败 → ≥2 种替代路径后才宣布失败

## 模型切换

- **Opus**：规划、架构设计、复杂推理、代码审查
- **Sonnet**：日常编码执行、快速迭代、子代理默认
- Adaptive Thinking：max（安全审计）> high（规划）> medium（日常）> low（文件操作）

## 反模式黑名单（34 条）

1. 顺序 grep 循环 → Explore 子代理
2. 读不会编辑的文件 → 委派子代理
3. compaction 后重建上下文 → /clear + /catchup
4. 跳过验证就标完成 → Hooks 硬性阻止
5. 推脱工作 → Stop prompt hook 反合理化门禁
6. 散弹式调试 → 系统化诊断，一次改一个
7. 全程用同一个模型 → Opus 规划 + Sonnet 执行
8. 不评估成本就启动 Agent Teams → 预算估算
9. Agent 行为无监控 → OTel + hook 追踪
10. 忽略漂移信号 → Drift Detection 自动暂停
11. 单 skill 手动串联 → 四模式编排
12. 1M 窗口下仍频繁 /clear → 充分利用，80% 再 compact
13. 一次性任务用 /loop → 用 /batch
14. 给 Agent 塞完整文档 → 只喂最小必要上下文（500 Token）
15. 会话结束不更新知识库 → 3 分钟 SOP 强制执行

## 自动学习

用户纠正时，提取学习点写入规则或 context/solved-problems.md。置信度分级：HIGH→规则，MEDIUM→最佳实践，LOW→注意事项。纠正一次，永不再犯。

## 搜索时间锚定

技术/库/最佳实践查询必须加当前年份。Hook 层 + 认知层双保险。

## 中国 AI 模型

中国 AI 模型的名称、价格、版本必须联网搜索验证，禁止凭记忆。

## Output Discipline

- 代码完成触及 3+ 文件且验证通过 → 建议 CHANGELOG 条目
- 新项目首次会话 → 提醒 `/insights`
- Commit 格式：`type(scope): description`（hook 强制）
