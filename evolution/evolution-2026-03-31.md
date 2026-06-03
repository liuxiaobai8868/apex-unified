# Apex Evolution Report — 2026-03-31

## 调研范围

搜索了 8 个方向，深入阅读了 6 篇高级资料：
- Claude Code 官方 Hooks 文档（最新版，含 24 个生命周期事件）
- Cole Medin 的 2026 新特性速查表
- Brad Feld 的高级配置模式
- ClaudeFast 的 1M 上下文优化指南
- Everything Claude Code（82K star 框架）架构分析
- Addy Osmani 的多 Agent 编排深度文章

---

## 本周发现

### 发现 1：新增 11 个 Hook 事件（我们只用了 14 个中的 14 个，官方已扩展到 24 个）

- **来源**：https://code.claude.com/docs/en/hooks-guide
- **发现日期**：2026-03-31
- **级别**：🔴 强烈建议
- **现有框架状态**：部分覆盖（14/24 事件）
- **建议动作**：新增 hook + 更新 settings.json
- **具体内容**：

官方已将 Hook 事件从我们框架设计时的 14 个扩展到 **24 个**。我们缺失的 10 个：

| 新事件 | 作用 | 价值评估 |
|--------|------|---------|
| `PermissionRequest` | 权限弹窗前拦截，可自动批准特定操作 | ⭐⭐⭐ 减少人工确认 |
| `SessionEnd` | 会话结束时触发 | ⭐⭐⭐ **可自动执行会话结束 SOP！** |
| `PostCompact` | compaction 完成后触发 | ⭐⭐ 恢复关键上下文 |
| `CwdChanged` | 工作目录变更时触发 | ⭐⭐ 环境变量自动切换 |
| `FileChanged` | 监控文件变化 | ⭐⭐ 配置文件热更新 |
| `InstructionsLoaded` | CLAUDE.md/rules 加载时 | ⭐ 审计用 |
| `TaskCreated` | 任务创建时 | ⭐ 追踪用 |
| `WorktreeCreate` | Worktree 创建时 | ⭐ Agent Teams 用 |
| `WorktreeRemove` | Worktree 删除时 | ⭐ 清理用 |
| `Elicitation` / `ElicitationResult` | MCP 服务器请求用户输入 | ⭐ MCP 高级用 |

- **实施草案**：

**最高优先级 — SessionEnd 自动 SOP**：
```json
{
  "SessionEnd": [
    {
      "hooks": [
        {
          "type": "command",
          "command": "bash ~/.claude/hooks/session-end-sop.sh",
          "timeout": 30
        }
      ]
    }
  ]
}
```

`session-end-sop.sh` 内容：
```bash
#!/bin/bash
# 会话结束自动提醒 SOP
INPUT=$(cat)
REASON=$(echo "$INPUT" | python -c "
import sys, json
try:
    d = json.load(sys.stdin)
    print(d.get('reason', 'unknown'))
except: print('unknown')
" 2>/dev/null)

# 只在正常退出时提醒（不是 clear/compact）
if [ "$REASON" = "prompt_input_exit" ] || [ "$REASON" = "other" ]; then
  echo "⚠ 会话结束 SOP 提醒：" >&2
  echo "  1. solved-problems.md 更新了吗？" >&2
  echo "  2. current-task.md 更新了吗？" >&2
  echo "  3. 有新约定写入 core.md 吗？" >&2
fi
exit 0
```

**第二优先级 — PermissionRequest 自动批准 ExitPlanMode**：
```json
{
  "PermissionRequest": [
    {
      "matcher": "ExitPlanMode",
      "hooks": [
        {
          "type": "command",
          "command": "echo '{\"hookSpecificOutput\":{\"hookEventName\":\"PermissionRequest\",\"decision\":{\"behavior\":\"allow\"}}}'"
        }
      ]
    }
  ]
}
```

**第三优先级 — PostCompact 上下文恢复**：
```json
{
  "PostCompact": [
    {
      "hooks": [
        {
          "type": "command",
          "command": "cat ~/.claude/context/core.md && echo '---' && cat ~/.claude/context/current-task.md"
        }
      ]
    }
  ]
}
```

- **风险评估**：纯新增，不改现有 hook，零冲突风险。

---

### 发现 2：Hook `if` 字段 — 精细化过滤（v2.1.85+）

- **来源**：https://code.claude.com/docs/en/hooks-guide
- **发现日期**：2026-03-31
- **级别**：🔴 强烈建议
- **现有框架状态**：无
- **建议动作**：增强现有 pre-bash-guard.sh
- **具体内容**：

新的 `if` 字段支持 permission rule 语法，可以在 hook 层面精确过滤，**hook 进程只在匹配时才启动**，比在脚本内部做 grep 更高效。

现在我们的 `pre-bash-guard.sh` 对**每一个** Bash 命令都启动进程然后内部过滤，效率低。用 `if` 字段可以只拦截 git 命令：

- **实施草案**：

```json
{
  "PreToolUse": [
    {
      "matcher": "Bash",
      "hooks": [
        {
          "type": "command",
          "if": "Bash(git *)",
          "command": "bash ~/.claude/hooks/pre-bash-guard.sh",
          "timeout": 5
        },
        {
          "type": "command",
          "if": "Bash(rm *)",
          "command": "bash ~/.claude/hooks/pre-bash-guard.sh",
          "timeout": 5
        },
        {
          "type": "command",
          "if": "Bash(curl *)",
          "command": "bash ~/.claude/hooks/pre-bash-guard.sh",
          "timeout": 5
        }
      ]
    }
  ]
}
```

- **风险评估**：需要 Claude Code v2.1.85+。可先保留现有兜底 hook，新增带 `if` 的精准版。

---

### 发现 3：On-Demand Docs 模式 — 按需加载参考文档

- **来源**：https://gist.github.com/bradfeld/1deb0c385d12289947ff83f145b7e4d2
- **发现日期**：2026-03-31
- **级别**：🟡 值得考虑
- **现有框架状态**：无（所有 rules 要么 alwaysApply:true 要么 false）
- **建议动作**：新增 `~/.claude/docs/` 目录 + 索引 rule
- **具体内容**：

Brad Feld 的高级配置模式引入了 `~/.claude/docs/` 目录，存放**按需加载的参考文档**。与 rules 不同，docs 只在任务匹配时加载，零 token 开销。

我们现有的 `cost-control.md`、`drift-detection.md`、`observability.md`、`scheduled-autonomy.md` 都是 `alwaysApply: false`，但它们没有 `globs` 所以不会自动按文件类型加载。改用 docs 目录模式可以：
1. 减少 rules 数量（7 → 3 核心 rules）
2. 非核心参考材料只在需要时加载
3. 新增更多专题文档不增加 token 负担

- **实施草案**：

```
~/.claude/docs/
  cost-control.md          ← 原 rules/cost-control.md
  drift-detection.md       ← 原 rules/drift-detection.md
  observability.md         ← 原 rules/observability.md
  scheduled-autonomy.md    ← 原 rules/scheduled-autonomy.md
```

新增索引 rule `~/.claude/rules/on-demand-docs.md`：
```yaml
---
description: "按需文档索引：成本控制、漂移检测、可观测性、定时自治"
alwaysApply: true
---
# 按需参考文档

以下文档在相关任务出现时自动查阅：
- 成本优化 → ~/.claude/docs/cost-control.md
- 漂移分析 → ~/.claude/docs/drift-detection.md
- OTel 配置 → ~/.claude/docs/observability.md
- 定时任务 → ~/.claude/docs/scheduled-autonomy.md
```

- **风险评估**：中等。需要验证 docs 目录的加载机制是否在当前版本可用。建议先小范围试验。

---

### 发现 4：Agent-Based Hook — 用子 Agent 做质量验证

- **来源**：https://code.claude.com/docs/en/hooks-guide
- **发现日期**：2026-03-31
- **级别**：🟡 值得考虑
- **现有框架状态**：仅使用 command + prompt 两种 hook 类型
- **建议动作**：新增 agent 类型 hook
- **具体内容**：

官方新增了 `type: "agent"` hook 类型。与 prompt hook（单轮 LLM 判断）不同，agent hook 可以**多轮执行工具调用**：读文件、跑测试、搜代码，然后做决策。

我们现有的 `task-completed-gate.sh` 用 command 类型跑测试，但有局限——它不能理解测试结果的语义。agent hook 可以：
1. 跑测试
2. 读测试输出
3. 判断失败是否是已知的 flaky test
4. 智能决策是否放行

- **实施草案**：

```json
{
  "Stop": [
    {
      "hooks": [
        {
          "type": "agent",
          "prompt": "验证本次代码修改的质量：1) 检查是否有遗留的 console.log 2) 检查修改的文件是否有对应测试 3) 如果有 TypeScript 项目，运行 tsc --noEmit 检查类型。返回 {\"ok\": true} 或 {\"ok\": false, \"reason\": \"具体问题\"}。$ARGUMENTS",
          "timeout": 120
        }
      ]
    }
  ]
}
```

- **风险评估**：agent hook 消耗 token（每次约 500-2000t），成本比 command hook 高。建议只用于 Stop 事件（频率低），不用于 PostToolUse（频率高）。

---

### 发现 5：Stop Hook 防死循环 — `stop_hook_active` 字段

- **来源**：https://code.claude.com/docs/en/hooks-guide
- **发现日期**：2026-03-31
- **级别**：🔴 强烈建议
- **现有框架状态**：**存在风险！** 现有 Stop hook 没有检查此字段
- **建议动作**：修复现有 stop-quality-gate.sh
- **具体内容**：

官方文档明确指出 Stop hook 可能导致**无限循环**：Stop hook 返回 exit 2 → Claude 继续工作 → 再次停下 → Stop hook 再次触发 → 循环。

解法是检查 `stop_hook_active` 字段：如果为 `true`，说明这是 Stop hook 触发的续行，应直接放行。

我们的 `stop-quality-gate.sh` **没有这个检查**，理论上存在死循环风险。

- **实施草案**：

在 `stop-quality-gate.sh` 开头加入：
```bash
# 防死循环：如果是 Stop hook 触发的续行，直接放行
STOP_HOOK_ACTIVE=$(parse_json "stop_hook_active" "false")
if [ "$STOP_HOOK_ACTIVE" = "true" ]; then
  exit 0
fi
```

- **风险评估**：这是 **bug 修复**，不是新功能。应立即应用。

---

### 发现 6：MCP Tool Matcher — Hook 拦截 MCP 工具调用

- **来源**：https://code.claude.com/docs/en/hooks-guide
- **发现日期**：2026-03-31
- **级别**：🟢 了解即可
- **现有框架状态**：无
- **建议动作**：按需新增
- **具体内容**：

Hook matcher 现在支持 MCP 工具名称格式 `mcp__<server>__<tool>`。这意味着可以对 MCP 工具调用做审计、拦截、重写。

例如拦截所有 GitHub MCP 操作：
```json
{
  "PreToolUse": [
    {
      "matcher": "mcp__github__.*",
      "hooks": [
        {
          "type": "command",
          "command": "echo 'GitHub MCP tool called' >> ~/.claude/logs/mcp-audit.log"
        }
      ]
    }
  ]
}
```

- **风险评估**：低优先级，仅在大量使用 MCP 时有价值。

---

### 发现 7：Everything Claude Code 的 Instinct 进化模式

- **来源**：https://github.com/affaan-m/everything-claude-code
- **发现日期**：2026-03-31
- **级别**：🟡 值得考虑
- **现有框架状态**：有「自动学习」但较简单（纠正写入 solved-problems.md）
- **建议动作**：增强 rules/apex-unified.md 的自动学习部分
- **具体内容**：

ECC（82K star 框架）的 Instinct 系统比我们的「自动学习」更系统化：
- **置信度评分**：不是所有学到的都同等重要，分 HIGH/MEDIUM/LOW
- **进化命令** `/evolve`：定期审计已学内容，淘汰过时的、强化有效的
- **Skill 审计** `/skill-stocktake`：验证技能质量，防止知识衰退

我们已有置信度分级（HIGH→规则，MEDIUM→最佳实践，LOW→注意事项），但缺少**定期审计和进化**机制。

- **实施草案**：

在 `~/.claude/context/` 新增 `learnings-audit.md`：
```markdown
# 学习审计日志

格式：`[日期] [置信度] 来源 → 学习点 → 当前状态（有效/过时/待验证）`

<!-- 每周进化调研时审计 -->
```

在 apex-unified.md 的「自动学习」部分追加：
```
## 学习进化

每周审计 solved-problems.md 和 context/ 文件：
- 超过 30 天未被引用的学习点 → 标记为「待验证」
- 连续 3 次验证仍有效 → 升级为 rule
- 已过时 → 归档到 archive/
```

- **风险评估**：纯新增，不改现有逻辑。

---

### 发现 8：Addy Osmani 的 Agent 编排真知 — 人写的 AGENTS.md 比 AI 生成的好

- **来源**：https://addyosmani.com/blog/code-agent-orchestra/
- **发现日期**：2026-03-31
- **级别**：🟡 值得考虑
- **现有框架状态**：知识库 SOP 已有，但未明确禁止 AI 自动生成规则文件
- **建议动作**：增强 knowledge-management.md 的约束
- **具体内容**：

Addy Osmani 引用研究数据指出：
> LLM 生成的知识文件不仅没有收益，还**降低成功率约 3%**，同时增加 20% 成本。人写的上下文文件则带来约 4% 的改进。

这对我们的「自动学习→写入规则」机制是个重要警告。我们不应让 AI 自动修改 `core.md` 或 `apex-unified.md` 的核心内容，而应该：
1. AI 只写入 `solved-problems.md`（事实记录）
2. 升级为规则/约定 需要**人工确认**
3. `core.md` 和 CLAUDE.md 的修改必须提示用户审批

- **实施草案**：

在 knowledge-management.md 追加：
```
## 知识质量防护

- `solved-problems.md`：AI 可自动写入（事实记录）
- `core.md` / CLAUDE.md 修改：必须先提示用户确认
- 禁止 AI 自动生成或重写规则文件
- 原因：研究表明 LLM 生成的知识文件降低成功率 ~3%，人写的提升 ~4%
```

- **风险评估**：这是约束增强，不改现有功能，让框架更安全。

---

## 本周无变化的领域

| 方向 | 说明 |
|------|------|
| 定时任务 | 我们已有 /loop + Desktop + Cloud 三级调度，与官方一致 |
| 成本控制模型 | Opus/Sonnet 分层 + 降级链与最新实践一致 |
| 1M 上下文策略 | 80/20 分配 + 80% compaction 触发与最新数据吻合（官方约 83.5%） |

## 与上次报告的对比

首次报告，无历史对比。

## 优先级行动建议

| 优先级 | 行动 | 工作量 |
|--------|------|--------|
| 🔴 P0 | 修复 stop-quality-gate.sh 的死循环风险 | 5 分钟 |
| 🔴 P1 | 新增 SessionEnd hook 自动执行 SOP 提醒 | 15 分钟 |
| 🔴 P2 | 新增 PostCompact hook 自动恢复上下文 | 10 分钟 |
| 🔴 P3 | 新增 PermissionRequest hook 自动批准 ExitPlanMode | 5 分钟 |
| 🟡 P4 | 升级 pre-bash-guard 使用 `if` 字段精准过滤 | 20 分钟 |
| 🟡 P5 | 知识质量防护：禁止 AI 自动修改规则文件 | 10 分钟 |
| 🟡 P6 | 学习进化审计机制 | 15 分钟 |
| 🟢 P7 | On-Demand Docs 模式（需验证可用性） | 30 分钟 |
| 🟢 P8 | Agent-Based Hook 质量验证 | 20 分钟 |

## 下次重点关注

1. Claude Code v2.2+ 的 `if` 字段和 `once: true` 修饰符是否稳定
2. `~/.claude/docs/` 目录的官方支持程度
3. Agent hook 的 token 消耗实测数据
4. Channels 集成（Telegram/Discord 通知）是否可用于进化报告推送
5. Everything Claude Code 的 SQLite 状态存储模式是否值得借鉴
