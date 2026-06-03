#!/bin/bash
# ============================================================================
# Apex Unified Framework — Self-Contained Installer
# Version: 1.0
# 适用: Windows (Git Bash) / macOS / Linux
#
# 功能:
#   - 自动备份现有 ~/.claude/ 配置
#   - 创建完整目录结构
#   - 写入所有规则、Hook、模板、上下文文件
#   - 智能合并 settings.json（保留用户现有插件配置）
#   - 自动检测 python3/python 兼容性并修补 Hook
#   - 生成 CLAUDE.md 模板（如当前目录不存在）
# ============================================================================

set -e

# --- 颜色定义 ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

info()    { echo -e "${CYAN}[INFO]${NC} $1"; }
success() { echo -e "${GREEN}[OK]${NC} $1"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
error()   { echo -e "${RED}[ERROR]${NC} $1"; }

CLAUDE_DIR="$HOME/.claude"
BACKUP_DIR="$CLAUDE_DIR/backup-$(date +%Y%m%d-%H%M%S)"

echo ""
echo -e "${BLUE}============================================${NC}"
echo -e "${BLUE}   Apex Unified Framework Installer v1.0    ${NC}"
echo -e "${BLUE}============================================${NC}"
echo ""

# ============================================================================
# Step 0: 检测 Python 可用性
# ============================================================================
info "检测 Python 环境..."

PYTHON_CMD=""
if command -v python3 &>/dev/null && python3 -c "import json" &>/dev/null 2>&1; then
  PYTHON_CMD="python3"
  success "检测到 python3"
elif command -v python &>/dev/null && python -c "import json" &>/dev/null 2>&1; then
  PYTHON_CMD="python"
  success "检测到 python (将替换 hook 中的 python3 引用)"
else
  warn "未检测到 Python！部分 hook 功能可能受限。"
  warn "建议安装 Python 3.8+ 后重新运行。"
  PYTHON_CMD=""
fi

# ============================================================================
# Step 1: 备份现有配置
# ============================================================================
info "检查现有配置..."

if [ -d "$CLAUDE_DIR" ]; then
  # Check if there's anything worth backing up
  HAS_CONTENT=false
  for check_path in "$CLAUDE_DIR/rules" "$CLAUDE_DIR/hooks" "$CLAUDE_DIR/context" "$CLAUDE_DIR/templates" "$CLAUDE_DIR/settings.json"; do
    if [ -e "$check_path" ]; then
      HAS_CONTENT=true
      break
    fi
  done

  if [ "$HAS_CONTENT" = true ]; then
    info "发现现有配置，备份到 $BACKUP_DIR ..."
    mkdir -p "$BACKUP_DIR"
    for item in rules hooks context templates settings.json; do
      if [ -e "$CLAUDE_DIR/$item" ]; then
        cp -r "$CLAUDE_DIR/$item" "$BACKUP_DIR/" 2>/dev/null || true
      fi
    done
    success "备份完成: $BACKUP_DIR"
  else
    info "现有目录为空，跳过备份"
  fi
else
  info "首次安装，无需备份"
fi

# ============================================================================
# Step 2: 创建目录结构
# ============================================================================
info "创建目录结构..."

for dir in rules hooks context templates archive logs; do
  mkdir -p "$CLAUDE_DIR/$dir"
done

success "目录结构就绪"

# ============================================================================
# Step 3: 写入规则文件 (7 个)
# ============================================================================
info "写入规则文件..."

# --- rules/apex-unified.md ---
cat > "$CLAUDE_DIR/rules/apex-unified.md" << 'APEX_UNIFIED_RULE_EOF'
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
APEX_UNIFIED_RULE_EOF

# --- rules/cost-control.md ---
cat > "$CLAUDE_DIR/rules/cost-control.md" << 'COST_CONTROL_EOF'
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
COST_CONTROL_EOF

# --- rules/drift-detection.md ---
cat > "$CLAUDE_DIR/rules/drift-detection.md" << 'DRIFT_DETECTION_EOF'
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
DRIFT_DETECTION_EOF

# --- rules/knowledge-management.md ---
cat > "$CLAUDE_DIR/rules/knowledge-management.md" << 'KNOWLEDGE_MGMT_EOF'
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
KNOWLEDGE_MGMT_EOF

# --- rules/observability.md ---
cat > "$CLAUDE_DIR/rules/observability.md" << 'OBSERVABILITY_EOF'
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
OBSERVABILITY_EOF

# --- rules/output-and-search.md ---
cat > "$CLAUDE_DIR/rules/output-and-search.md" << 'OUTPUT_SEARCH_EOF'
---
description: "Output discipline + search time anchor + Chinese AI model verification."
alwaysApply: true
---

# Output Discipline

## Changelog Awareness
代码完成触及 3+ 文件且验证通过 → 建议 CHANGELOG 条目（不自动添加）。

## Conventional Commits
格式：`type(scope): description`。Valid types: feat | fix | refactor | test | docs | chore | style | perf | ci | build | revert

## Sequential Thinking
调试第 3 轮无根因 → 用 sequentialthinking MCP 结构化假设排除。

# Search Time-Anchoring

技术/库/最佳实践/安全查询 → **必须**加当前年份。
永恒概念（数学、物理）→ 无需。
Hook 层（PreToolUse/WebSearch 自动注入）+ 认知层双保险。

# Chinese AI Model Verification

中国 AI 模型（Kimi · MiniMax · Qwen · GLM · DeepSeek · 文心 · 星火 · 零一 · 阶跃 · 百川）的名称、版本、价格、协议 → **必须联网搜索**，禁止凭记忆。搜索含当前年份，交叉验证 ≥2 来源。
OUTPUT_SEARCH_EOF

# --- rules/scheduled-autonomy.md ---
cat > "$CLAUDE_DIR/rules/scheduled-autonomy.md" << 'SCHED_AUTONOMY_EOF'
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
SCHED_AUTONOMY_EOF

success "规则文件写入完成 (7 个)"

# ============================================================================
# Step 4: 写入 Hook 文件 (17 个)
# ============================================================================
info "写入 Hook 文件..."

# --- hooks/config-change.sh ---
cat > "$CLAUDE_DIR/hooks/config-change.sh" << 'HOOK_EOF'
#!/bin/bash
# ConfigChange Hook: Audit configuration changes
INPUT=$(cat)
LOG_DIR="$HOME/.claude/logs"
mkdir -p "$LOG_DIR"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
echo "[$TIMESTAMP] ConfigChange: $INPUT" >> "$LOG_DIR/config-audit.log" 2>/dev/null
exit 0
HOOK_EOF

# --- hooks/drift-detector.sh ---
cat > "$CLAUDE_DIR/hooks/drift-detector.sh" << 'HOOK_EOF'
#!/bin/bash
# PostToolUse Drift Detector: Statistical drift detection via sliding window
# Async, non-blocking. Alerts via stderr on efficiency drift or error spirals.

INPUT=$(cat)

parse_json() {
  local FIELD="$1" DEFAULT="$2"
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq -r ".$FIELD // \"$DEFAULT\"" 2>/dev/null
  else
    echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    keys = '$FIELD'.split('.')
    v = d
    for k in keys:
        v = v.get(k, '$DEFAULT') if isinstance(v, dict) else '$DEFAULT'
    print(v if v is not None else '$DEFAULT')
except: print('$DEFAULT')
" 2>/dev/null || echo "$DEFAULT"
  fi
}

TOOL_NAME=$(parse_json "tool_name" "unknown")
TOOL_SUCCESS=$(parse_json "success" "true")

python3 -c "
import json, sys, os

window_file = os.path.expanduser('~/.claude/logs/drift-window.json')
os.makedirs(os.path.dirname(window_file), exist_ok=True)
tool_name = '$TOOL_NAME'
success = '$TOOL_SUCCESS' == 'true'

# Classify tool
read_tools = {'Read','Grep','Glob','WebSearch','WebFetch'}
write_tools = {'Write','Edit','NotebookEdit'}
tool_type = 'read' if tool_name in read_tools else ('write' if tool_name in write_tools else 'other')

try:
    with open(window_file, 'r') as f: window = json.load(f)
except: window = {'events': [], 'check_counter': 0}

window['events'].append({'tool': tool_name, 'type': tool_type, 'success': success})
window['events'] = window['events'][-20:]
window['check_counter'] = window.get('check_counter', 0) + 1

alerts = []
if window['check_counter'] >= 10:
    window['check_counter'] = 0
    events = window['events']
    total = len(events)
    if total >= 10:
        reads = sum(1 for e in events if e['type'] == 'read')
        writes = sum(1 for e in events if e['type'] == 'write')
        failures = sum(1 for e in events if not e['success'])
        if reads/total >= 0.8 and writes == 0:
            alerts.append(f'DRIFT WARNING: {reads/total*100:.0f}% reads, 0 writes in last {total} calls. Produce visible results.')
        if failures/total >= 0.3:
            alerts.append(f'ERROR RATE WARNING: {failures/total*100:.0f}% failure rate. Consider changing strategy.')
    consecutive = 0
    for e in reversed(events):
        if not e['success']: consecutive += 1
        else: break
    if consecutive >= 3:
        alerts.append(f'ERROR SPIRAL: {consecutive} consecutive failures. MUST try different approach.')

with open(window_file, 'w') as f: json.dump(window, f)
for a in alerts: print(a, file=sys.stderr)
" 2>&2

exit 0
HOOK_EOF

# --- hooks/notify.sh ---
cat > "$CLAUDE_DIR/hooks/notify.sh" << 'HOOK_EOF'
#!/bin/bash
# Notification Hook: Cross-platform desktop notifications
# Async. Sends notification when Claude Code needs attention.

INPUT=$(cat)

parse_json() {
  local FIELD="$1" DEFAULT="$2"
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq -r ".$FIELD // \"$DEFAULT\"" 2>/dev/null
  else
    echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    keys = '$FIELD'.split('.')
    v = d
    for k in keys:
        v = v.get(k, '$DEFAULT') if isinstance(v, dict) else '$DEFAULT'
    print(v if v is not None else '$DEFAULT')
except: print('$DEFAULT')
" 2>/dev/null || echo "$DEFAULT"
  fi
}

TITLE=$(parse_json "title" "Claude Code")
MESSAGE=$(parse_json "message" "Task requires attention")

# Cross-platform notification
if command -v powershell.exe &>/dev/null; then
  MSG_SAFE=$(echo "$MESSAGE" | sed "s/'/\\\\'/g" | head -c 200)
  powershell.exe -NoProfile -Command "
    [System.Reflection.Assembly]::LoadWithPartialName('System.Windows.Forms') | Out-Null
    \$n = New-Object System.Windows.Forms.NotifyIcon
    \$n.Icon = [System.Drawing.SystemIcons]::Information
    \$n.BalloonTipTitle = '$TITLE'
    \$n.BalloonTipText = '$MSG_SAFE'
    \$n.Visible = \$true
    \$n.ShowBalloonTip(5000)
    Start-Sleep -Seconds 6
    \$n.Dispose()
  " &>/dev/null &
elif command -v notify-send &>/dev/null; then
  notify-send "$TITLE" "$MESSAGE" &>/dev/null &
elif command -v osascript &>/dev/null; then
  osascript -e "display notification \"$MESSAGE\" with title \"$TITLE\"" &>/dev/null &
fi

exit 0
HOOK_EOF

# --- hooks/post-edit-format.sh ---
cat > "$CLAUDE_DIR/hooks/post-edit-format.sh" << 'HOOK_EOF'
#!/bin/bash
# PostToolUse Hook: Auto-format after Write/Edit
# Async, non-blocking. Detects file type and runs appropriate formatter.

INPUT=$(cat)

parse_json() {
  local FIELD="$1" DEFAULT="$2"
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq -r ".$FIELD // \"$DEFAULT\"" 2>/dev/null
  else
    echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    keys = '$FIELD'.split('.')
    v = d
    for k in keys:
        v = v.get(k, '$DEFAULT') if isinstance(v, dict) else '$DEFAULT'
    print(v if v is not None else '$DEFAULT')
except: print('$DEFAULT')
" 2>/dev/null || echo "$DEFAULT"
  fi
}

FILE_PATH=$(parse_json "tool_input.file_path" "")
[ -z "$FILE_PATH" ] && FILE_PATH=$(parse_json "tool_input.path" "")
[ -z "$FILE_PATH" ] && exit 0

# Prettier (JS/TS/CSS/JSON/MD)
if command -v npx &>/dev/null && [ -f "node_modules/.bin/prettier" ]; then
  case "$FILE_PATH" in
    *.ts|*.tsx|*.js|*.jsx|*.css|*.scss|*.json|*.md)
      npx prettier --write "$FILE_PATH" 2>/dev/null
      ;;
  esac
fi

# Python black
if command -v black &>/dev/null; then
  case "$FILE_PATH" in
    *.py)
      black --quiet "$FILE_PATH" 2>/dev/null
      ;;
  esac
fi

exit 0
HOOK_EOF

# --- hooks/pre-bash-guard.sh ---
cat > "$CLAUDE_DIR/hooks/pre-bash-guard.sh" << 'HOOK_EOF'
#!/bin/bash
# PreToolUse/Bash Hook: Git safety firewall + dangerous command interception
# Blocks force push to main, rm -rf /, git reset --hard (converts to stash)
# Enforces conventional commits via updatedInput

INPUT=$(cat)

parse_json() {
  local FIELD="$1" DEFAULT="$2"
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq -r ".$FIELD // \"$DEFAULT\"" 2>/dev/null
  else
    echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    keys = '$FIELD'.split('.')
    v = d
    for k in keys:
        v = v.get(k, '$DEFAULT') if isinstance(v, dict) else '$DEFAULT'
    print(v if v is not None else '$DEFAULT')
except: print('$DEFAULT')
" 2>/dev/null || echo "$DEFAULT"
  fi
}

COMMAND=$(parse_json "tool_input.command" "")

# --- BLOCK: Dangerous operations ---
# Force push to main/master
if echo "$COMMAND" | grep -qE 'git\s+push.*--force.*\b(main|master)\b|git\s+push.*\b(main|master)\b.*--force'; then
  echo "BLOCKED: Force push to main/master is not allowed." >&2
  exit 1
fi

# rm -rf on root or home
if echo "$COMMAND" | grep -qE 'rm\s+-rf\s+(/|~|\$HOME)\s*$'; then
  echo "BLOCKED: Destructive rm -rf on root/home." >&2
  exit 1
fi

# --- CONVERT: git reset --hard → git stash ---
if echo "$COMMAND" | grep -qE 'git\s+reset\s+--hard'; then
  SAFE_CMD=$(echo "$COMMAND" | sed 's/git reset --hard/git stash/')
  echo "CONVERTED: 'git reset --hard' → 'git stash' to preserve changes." >&2
  # Return updatedInput
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq --arg cmd "$SAFE_CMD" '.tool_input.command = $cmd'
  else
    python3 -c "
import json, sys
d = json.load(sys.stdin)
d['tool_input']['command'] = '''$SAFE_CMD'''
json.dump(d, sys.stdout)
" <<< "$INPUT"
  fi
  exit 0
fi

# --- BLOCK: curl pipe to shell ---
if echo "$COMMAND" | grep -qE 'curl.*\|\s*(bash|sh|zsh)'; then
  echo "BLOCKED: Piping curl to shell is dangerous. Download first, inspect, then run." >&2
  exit 1
fi

exit 0
HOOK_EOF

# --- hooks/pre-compact-dump.sh ---
cat > "$CLAUDE_DIR/hooks/pre-compact-dump.sh" << 'HOOK_EOF'
#!/bin/bash
# PreCompact Hook: Dump critical context to file before compaction
# Saves TodoWrite state, recent files, and decisions to recoverable markdown.

INPUT=$(cat)

DUMP_DIR="$HOME/.claude/logs"
mkdir -p "$DUMP_DIR"
DUMP_FILE="$DUMP_DIR/pre-compact-$(date +%Y%m%d-%H%M%S).md"

# Extract conversation summary from input
parse_json() {
  local FIELD="$1" DEFAULT="$2"
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq -r ".$FIELD // \"$DEFAULT\"" 2>/dev/null
  else
    echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    keys = '$FIELD'.split('.')
    v = d
    for k in keys:
        v = v.get(k, '$DEFAULT') if isinstance(v, dict) else '$DEFAULT'
    print(v if v is not None else '$DEFAULT')
except: print('$DEFAULT')
" 2>/dev/null || echo "$DEFAULT"
  fi
}

{
  echo "# Pre-Compaction Context Dump"
  echo "Timestamp: $(date '+%Y-%m-%d %H:%M:%S')"
  echo ""

  # Git state
  if command -v git &>/dev/null && git rev-parse --is-inside-work-tree &>/dev/null; then
    echo "## Git State"
    echo "Branch: $(git branch --show-current 2>/dev/null)"
    echo "Last commit: $(git log --oneline -1 2>/dev/null)"
    echo ""
    DIRTY=$(git diff --name-only 2>/dev/null)
    if [ -n "$DIRTY" ]; then
      echo "## Modified Files"
      echo "$DIRTY"
      echo ""
    fi
  fi

  # Recent edits (last 5 modified files)
  echo "## Recently Modified (last 10 min)"
  find . -name "*.ts" -o -name "*.tsx" -o -name "*.js" -o -name "*.jsx" -o -name "*.py" -o -name "*.md" 2>/dev/null \
    | xargs stat -c '%Y %n' 2>/dev/null \
    | sort -rn | head -5 | awk '{print $2}' || echo "(none detected)"
  echo ""

} > "$DUMP_FILE" 2>/dev/null

echo "Context saved to $DUMP_FILE" >&2
exit 0
HOOK_EOF

# --- hooks/pre-search-time-anchor.sh ---
cat > "$CLAUDE_DIR/hooks/pre-search-time-anchor.sh" << 'HOOK_EOF'
#!/bin/bash
# PreToolUse/WebSearch Hook: Inject current year into search queries
# Prevents stale results from 2023-2024 for tech queries.

INPUT=$(cat)

parse_json() {
  local FIELD="$1" DEFAULT="$2"
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq -r ".$FIELD // \"$DEFAULT\"" 2>/dev/null
  else
    echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    keys = '$FIELD'.split('.')
    v = d
    for k in keys:
        v = v.get(k, '$DEFAULT') if isinstance(v, dict) else '$DEFAULT'
    print(v if v is not None else '$DEFAULT')
except: print('$DEFAULT')
" 2>/dev/null || echo "$DEFAULT"
  fi
}

QUERY=$(parse_json "tool_input.query" "")
YEAR=$(date +%Y)

# Skip if query already contains a 4-digit year
if echo "$QUERY" | grep -qE '\b20[0-9]{2}\b'; then
  exit 0
fi

# Skip timeless queries (math, physics, algorithms)
TIMELESS="algorithm|theorem|equation|formula|proof|calculus|physics|chemistry|biology|history|ancient"
if echo "$QUERY" | grep -qiE "$TIMELESS"; then
  exit 0
fi

# Inject year
NEW_QUERY="$QUERY $YEAR"

if command -v jq &>/dev/null; then
  echo "$INPUT" | jq --arg q "$NEW_QUERY" '.tool_input.query = $q'
else
  python3 -c "
import json, sys
d = json.load(sys.stdin)
d['tool_input']['query'] = '$NEW_QUERY'
json.dump(d, sys.stdout)
" <<< "$INPUT"
fi

exit 0
HOOK_EOF

# --- hooks/session-context-inject.sh ---
cat > "$CLAUDE_DIR/hooks/session-context-inject.sh" << 'HOOK_EOF'
#!/bin/bash
# SessionStart Hook: Inject git context (branch, commits, dirty files)
# Provides immediate situational awareness at session start.

echo "=== Session Context ==="

# Git info
if command -v git &>/dev/null && git rev-parse --is-inside-work-tree &>/dev/null 2>&1; then
  BRANCH=$(git branch --show-current 2>/dev/null || echo "detached")
  LAST_COMMIT=$(git log --oneline -1 2>/dev/null || echo "no commits")
  DIRTY_COUNT=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')

  echo "Branch: $BRANCH"
  echo "Last commit: $LAST_COMMIT"
  echo "Dirty files: $DIRTY_COUNT"

  if [ "$DIRTY_COUNT" -gt 0 ] && [ "$DIRTY_COUNT" -le 10 ]; then
    echo "Modified:"
    git status --porcelain 2>/dev/null | head -10
  fi
else
  echo "Not in a git repository"
fi

# Check for CLAUDE.md
if [ -f "CLAUDE.md" ]; then
  echo "CLAUDE.md: present"
else
  echo "CLAUDE.md: not found (consider creating one)"
fi

# Check for context pack
if [ -d ".claude/context" ]; then
  CTX_COUNT=$(find .claude/context -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
  echo "Context files: $CTX_COUNT"
fi

echo "=== End Context ==="
exit 0
HOOK_EOF

# --- hooks/setup-otel.sh ---
cat > "$CLAUDE_DIR/hooks/setup-otel.sh" << 'HOOK_EOF'
#!/bin/bash
# Apex Unified OTel Setup: One-time configuration for observability
# Run: bash ~/.claude/hooks/setup-otel.sh

echo "=== Apex Unified Observability Setup ==="
echo ""

SHELL_RC="$HOME/.bashrc"
[ -f "$HOME/.zshrc" ] && SHELL_RC="$HOME/.zshrc"

if grep -q "CLAUDE_CODE_ENABLE_TELEMETRY" "$SHELL_RC" 2>/dev/null; then
  echo "OTel already configured in $SHELL_RC"
  grep "CLAUDE_CODE\|OTEL_" "$SHELL_RC" 2>/dev/null
  exit 0
fi

cat >> "$SHELL_RC" << 'OTEL_CONFIG'

# === Apex Unified OpenTelemetry ===
export CLAUDE_CODE_ENABLE_TELEMETRY=1
export OTEL_METRICS_EXPORTER=console
export OTEL_LOGS_EXPORTER=console
export OTEL_METRIC_EXPORT_INTERVAL=60000
# Privacy: uncomment to enable (debugging only)
# export OTEL_LOG_USER_PROMPTS=1
# export OTEL_LOG_TOOL_DETAILS=1
OTEL_CONFIG

echo "Written to $SHELL_RC. Restart terminal or: source $SHELL_RC"
echo "To upgrade to Grafana: change exporter to 'otlp' + set OTEL_EXPORTER_OTLP_ENDPOINT"
HOOK_EOF

# --- hooks/skill-forced-eval.sh ---
cat > "$CLAUDE_DIR/hooks/skill-forced-eval.sh" << 'HOOK_EOF'
#!/bin/bash
# UserPromptSubmit Hook: Force-evaluate available skills for each user prompt
# Ensures skills are considered before manual execution.

INPUT=$(cat)

parse_json() {
  local FIELD="$1" DEFAULT="$2"
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq -r ".$FIELD // \"$DEFAULT\"" 2>/dev/null
  else
    echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    keys = '$FIELD'.split('.')
    v = d
    for k in keys:
        v = v.get(k, '$DEFAULT') if isinstance(v, dict) else '$DEFAULT'
    print(v if v is not None else '$DEFAULT')
except: print('$DEFAULT')
" 2>/dev/null || echo "$DEFAULT"
  fi
}

PROMPT=$(parse_json "prompt" "")

# Log prompt for skill matching (no sensitive data, just length)
PROMPT_LEN=${#PROMPT}
if [ "$PROMPT_LEN" -gt 0 ]; then
  LOG_DIR="$HOME/.claude/logs"
  mkdir -p "$LOG_DIR"
  TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
  echo "[$TIMESTAMP] UserPrompt: ${PROMPT_LEN} chars" >> "$LOG_DIR/skill-eval.log" 2>/dev/null
fi

exit 0
HOOK_EOF

# --- hooks/statusline.sh ---
cat > "$CLAUDE_DIR/hooks/statusline.sh" << 'HOOK_EOF'
#!/bin/bash
# StatusLine: Show branch, modified files, hook count

STATUS=""

# Git branch
if command -v git &>/dev/null && git rev-parse --is-inside-work-tree &>/dev/null 2>&1; then
  BRANCH=$(git branch --show-current 2>/dev/null || echo "?")
  DIRTY=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  STATUS="⎇ $BRANCH"
  [ "$DIRTY" -gt 0 ] && STATUS="$STATUS ±$DIRTY"
fi

# Hook count
HOOK_COUNT=$(find ~/.claude/hooks -name "*.sh" 2>/dev/null | wc -l | tr -d ' ')
STATUS="$STATUS | ⚡$HOOK_COUNT hooks"

echo "$STATUS"
HOOK_EOF

# --- hooks/stop-failure-logger.sh ---
cat > "$CLAUDE_DIR/hooks/stop-failure-logger.sh" << 'HOOK_EOF'
#!/bin/bash
# StopFailure Hook: Log API errors + desktop notification
# Async, non-blocking. Cannot control behavior, observability only.

INPUT=$(cat)

parse_json() {
  local FIELD="$1" DEFAULT="$2"
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq -r ".$FIELD // \"$DEFAULT\"" 2>/dev/null
  else
    echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    keys = '$FIELD'.split('.')
    v = d
    for k in keys:
        v = v.get(k, '$DEFAULT') if isinstance(v, dict) else '$DEFAULT'
    print(v if v is not None else '$DEFAULT')
except: print('$DEFAULT')
" 2>/dev/null || echo "$DEFAULT"
  fi
}

ERROR_TYPE=$(parse_json "error" "unknown")
ERROR_DETAILS=$(parse_json "error_details" "")
SESSION_ID="${CLAUDE_SESSION_ID:-unknown}"

LOG_DIR="$HOME/.claude/logs"
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/api-errors.log"

# Rotate if > 1MB
if [ -f "$LOG_FILE" ]; then
  SIZE=$(stat -c%s "$LOG_FILE" 2>/dev/null || stat -f%z "$LOG_FILE" 2>/dev/null || echo 0)
  [ "$SIZE" -gt 1048576 ] && mv "$LOG_FILE" "$LOG_FILE.old"
fi

TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
echo "[$TIMESTAMP] session=$SESSION_ID error=$ERROR_TYPE details=$ERROR_DETAILS" >> "$LOG_FILE"

# Desktop notification (cross-platform)
MSG="$ERROR_TYPE: $(echo "$ERROR_DETAILS" | head -c 200)"
if command -v powershell.exe &>/dev/null; then
  # Windows/WSL
  powershell.exe -NoProfile -Command "
    [System.Reflection.Assembly]::LoadWithPartialName('System.Windows.Forms') | Out-Null
    \$n = New-Object System.Windows.Forms.NotifyIcon
    \$n.Icon = [System.Drawing.SystemIcons]::Warning
    \$n.BalloonTipIcon = 'Error'
    \$n.BalloonTipTitle = 'Claude Code API Error'
    \$n.BalloonTipText = '$MSG'
    \$n.Visible = \$true
    \$n.ShowBalloonTip(5000)
    Start-Sleep -Seconds 6
    \$n.Dispose()
  " &>/dev/null &
elif command -v notify-send &>/dev/null; then
  # Linux
  notify-send "Claude Code API Error" "$MSG" --urgency=critical &>/dev/null &
elif command -v osascript &>/dev/null; then
  # macOS
  osascript -e "display notification \"$MSG\" with title \"Claude Code API Error\"" &>/dev/null &
fi

exit 0
HOOK_EOF

# --- hooks/stop-quality-gate.sh ---
cat > "$CLAUDE_DIR/hooks/stop-quality-gate.sh" << 'HOOK_EOF'
#!/bin/bash
# Stop Hook [command]: Smart quality gate
# Detects code modifications in last assistant message, runs tsc/lint if found.
# No code changes → skip (exit 0). Failures → exit 2 (feedback, force fix).

INPUT=$(cat)

parse_json() {
  local FIELD="$1" DEFAULT="$2"
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq -r ".$FIELD // \"$DEFAULT\"" 2>/dev/null
  else
    echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    keys = '$FIELD'.split('.')
    v = d
    for k in keys:
        v = v.get(k, '$DEFAULT') if isinstance(v, dict) else '$DEFAULT'
    print(v if v is not None else '$DEFAULT')
except: print('$DEFAULT')
" 2>/dev/null || echo "$DEFAULT"
  fi
}

LAST_MSG=$(parse_json "last_assistant_message" "")

# Detect code modification signals
CODE_SIGNALS="Write\|Edit\|created file\|modified\|updated\|wrote to\|saved\|refactored"
if ! echo "$LAST_MSG" | grep -qi "$CODE_SIGNALS"; then
  exit 0
fi

ERRORS=""

# TypeScript check
if [ -f "tsconfig.json" ] && command -v npx &>/dev/null; then
  TSC_OUT=$(npx tsc --noEmit 2>&1)
  TSC_EXIT=$?
  if [ $TSC_EXIT -ne 0 ]; then
    ERR_COUNT=$(echo "$TSC_OUT" | grep -c "error TS")
    ERRORS="${ERRORS}TypeScript: $ERR_COUNT errors found.\n$(echo "$TSC_OUT" | grep "error TS" | head -5)\n\n"
  fi
fi

# ESLint check
if [ -f ".eslintrc.json" ] || [ -f ".eslintrc.js" ] || [ -f "eslint.config.js" ] || [ -f "eslint.config.mjs" ]; then
  if command -v npx &>/dev/null; then
    LINT_OUT=$(npx eslint . --quiet 2>&1)
    LINT_EXIT=$?
    if [ $LINT_EXIT -ne 0 ]; then
      WARN_COUNT=$(echo "$LINT_OUT" | grep -c "warning\|error" || echo "0")
      ERRORS="${ERRORS}ESLint: issues found.\n$(echo "$LINT_OUT" | tail -5)\n\n"
    fi
  fi
fi

if [ -n "$ERRORS" ]; then
  echo -e "Quality gate FAILED. Fix before completing:\n$ERRORS" >&2
  exit 2
fi

exit 0
HOOK_EOF

# --- hooks/subagent-tracker.sh ---
cat > "$CLAUDE_DIR/hooks/subagent-tracker.sh" << 'HOOK_EOF'
#!/bin/bash
# SubagentStart/Stop Hook: Track Agent Teams lifecycle
# Async. Logs agent start/stop with timestamps for observability.

INPUT=$(cat)

parse_json() {
  local FIELD="$1" DEFAULT="$2"
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq -r ".$FIELD // \"$DEFAULT\"" 2>/dev/null
  else
    echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    keys = '$FIELD'.split('.')
    v = d
    for k in keys:
        v = v.get(k, '$DEFAULT') if isinstance(v, dict) else '$DEFAULT'
    print(v if v is not None else '$DEFAULT')
except: print('$DEFAULT')
" 2>/dev/null || echo "$DEFAULT"
  fi
}

AGENT_ID=$(parse_json "agent_id" "unknown")
EVENT_TYPE=$(parse_json "event_type" "unknown")
SESSION_ID="${CLAUDE_SESSION_ID:-unknown}"

LOG_DIR="$HOME/.claude/logs"
mkdir -p "$LOG_DIR"

TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
echo "{\"ts\":\"$TIMESTAMP\",\"session\":\"$SESSION_ID\",\"event\":\"$EVENT_TYPE\",\"agent_id\":\"$AGENT_ID\"}" >> "$LOG_DIR/subagent-trace.jsonl"

exit 0
HOOK_EOF

# --- hooks/task-completed-gate.sh ---
cat > "$CLAUDE_DIR/hooks/task-completed-gate.sh" << 'HOOK_EOF'
#!/bin/bash
# TaskCompleted Hook: Force test/build verification before marking task complete
# exit 2 = feedback + continue (force fix), exit 0 = pass

ERRORS=""

# Run tests if available
if [ -f "package.json" ]; then
  # Check if test script exists
  HAS_TEST=$(python3 -c "
import json
try:
    with open('package.json') as f:
        d = json.load(f)
    print('yes' if 'test' in d.get('scripts', {}) else 'no')
except: print('no')
" 2>/dev/null || echo "no")

  if [ "$HAS_TEST" = "yes" ]; then
    TEST_OUT=$(npx vitest run --reporter=verbose 2>&1 || npm test 2>&1)
    TEST_EXIT=$?
    if [ $TEST_EXIT -ne 0 ]; then
      ERRORS="${ERRORS}Tests failed:\n$(echo "$TEST_OUT" | tail -10)\n\n"
    fi
  fi
fi

# TypeScript check
if [ -f "tsconfig.json" ] && command -v npx &>/dev/null; then
  TSC_OUT=$(npx tsc --noEmit 2>&1)
  if [ $? -ne 0 ]; then
    ERR_COUNT=$(echo "$TSC_OUT" | grep -c "error TS")
    ERRORS="${ERRORS}TypeScript: $ERR_COUNT type errors.\n$(echo "$TSC_OUT" | grep "error TS" | head -3)\n\n"
  fi
fi

# Python tests
if [ -f "pytest.ini" ] || [ -f "pyproject.toml" ] || [ -d "tests" ]; then
  if command -v pytest &>/dev/null; then
    PYTEST_OUT=$(pytest --tb=short -q 2>&1)
    if [ $? -ne 0 ]; then
      ERRORS="${ERRORS}Pytest failed:\n$(echo "$PYTEST_OUT" | tail -5)\n\n"
    fi
  fi
fi

if [ -n "$ERRORS" ]; then
  echo -e "Task verification FAILED. Fix before marking complete:\n$ERRORS" >&2
  exit 2
fi

exit 0
HOOK_EOF

# --- hooks/teammate-idle.sh ---
cat > "$CLAUDE_DIR/hooks/teammate-idle.sh" << 'HOOK_EOF'
#!/bin/bash
# TeammateIdle Hook: Log idle teammate events
INPUT=$(cat)
LOG_DIR="$HOME/.claude/logs"
mkdir -p "$LOG_DIR"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
echo "[$TIMESTAMP] TeammateIdle: $INPUT" >> "$LOG_DIR/teammate-events.log" 2>/dev/null
exit 0
HOOK_EOF

# --- hooks/tool-failure-diagnose.sh ---
cat > "$CLAUDE_DIR/hooks/tool-failure-diagnose.sh" << 'HOOK_EOF'
#!/bin/bash
# PostToolUseFailure Hook: Auto-diagnose tool failures + error spiral detection
# ≥3 same-type failures → exit 2 (soft pause). First/second → diagnostic hint.

INPUT=$(cat)

parse_json() {
  local FIELD="$1" DEFAULT="$2"
  if command -v jq &>/dev/null; then
    echo "$INPUT" | jq -r ".$FIELD // \"$DEFAULT\"" 2>/dev/null
  else
    echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    keys = '$FIELD'.split('.')
    v = d
    for k in keys:
        v = v.get(k, '$DEFAULT') if isinstance(v, dict) else '$DEFAULT'
    print(v if v is not None else '$DEFAULT')
except: print('$DEFAULT')
" 2>/dev/null || echo "$DEFAULT"
  fi
}

TOOL_NAME=$(parse_json "tool_name" "unknown")
ERROR_MSG=$(parse_json "error" "")
IS_INTERRUPT=$(parse_json "is_interrupt" "false")

[ "$IS_INTERRUPT" = "true" ] && exit 0

LOG_DIR="$HOME/.claude/logs"
mkdir -p "$LOG_DIR"
TRACKER="$LOG_DIR/error-tracker.json"
[ ! -f "$TRACKER" ] && echo '{}' > "$TRACKER"

ERROR_SIG="${TOOL_NAME}:$(echo "$ERROR_MSG" | head -c 80 | tr -d '"' | tr -d "'")"

COUNT=$(python3 -c "
import json, os
tracker = os.path.expanduser('~/.claude/logs/error-tracker.json')
try:
    with open(tracker, 'r') as f: data = json.load(f)
except: data = {}
sig = '${ERROR_SIG}'
data[sig] = data.get(sig, 0) + 1
count = data[sig]
if len(data) > 50:
    for k in sorted(data, key=data.get)[:len(data)-50]: del data[k]
with open(tracker, 'w') as f: json.dump(data, f)
print(count)
" 2>/dev/null || echo "1")

HINT=""
case "$ERROR_MSG" in
  *"command not found"*|*"not recognized"*) HINT="Missing tool. Check PATH or install dependency." ;;
  *"permission denied"*|*"EACCES"*) HINT="Permission issue. Check file ownership." ;;
  *"ENOENT"*|*"No such file"*|*"not found"*) HINT="Path not found. Verify path exists, use absolute path." ;;
  *"module"*"not found"*|*"Cannot find module"*) HINT="Missing dependency. Run npm install / pip install." ;;
  *"ECONNREFUSED"*|*"ETIMEDOUT"*) HINT="Network error. Check connectivity." ;;
  *"SyntaxError"*|*"Parse error"*) HINT="Syntax error. Review last edit." ;;
esac

if [ "$COUNT" -ge 3 ]; then
  echo "Error spiral detected: '$TOOL_NAME' failed $COUNT times with similar error." >&2
  echo "Same approach not working. MUST try a different strategy." >&2
  [ -n "$HINT" ] && echo "Diagnostic: $HINT" >&2
  exit 2
fi

[ -n "$HINT" ] && echo "Tool failure [$TOOL_NAME] (#$COUNT): $HINT" >&2
exit 0
HOOK_EOF

success "Hook 文件写入完成 (17 个)"

# Make hooks executable
chmod +x "$CLAUDE_DIR/hooks/"*.sh 2>/dev/null
success "Hook 文件已设置可执行权限"

# ============================================================================
# Step 5: 写入模板文件
# ============================================================================
info "写入模板文件..."

cat > "$CLAUDE_DIR/templates/session-start.md" << 'TEMPLATE_EOF'
# 会话启动模板

## 本次会话目标（唯一目标）
[一句话描述，如：实现用户登录 API 的 JWT 刷新机制]

## 相关上下文
[从 .claude/context/ 提取，≤ 300 Token]

## 本次禁止事项
- [具体限制 1]
- [具体限制 2]

## 完成标准（可验证）
- [ ] [验收条件 1]
- [ ] [验收条件 2]

## 不需要你做的事
- 不要修改 [范围]
- 不要主动添加功能
TEMPLATE_EOF

cat > "$CLAUDE_DIR/templates/session-end.md" << 'TEMPLATE_EOF'
# 会话结束提示词

请生成本次会话的结构化摘要：

1. 本次完成了什么（3 条以内，每条一句话）
2. 新增了哪些约定或规则（需写入 CLAUDE.md 或 core.md）
3. 遇到的问题和解法（写入 solved-problems.md 格式：`[日期] 问题 → 解法`）
4. 下次会话需要知道的关键信息
5. 建议的下一步行动（一句话）

格式：Markdown，≤ 300 字。
TEMPLATE_EOF

success "模板文件写入完成"

# ============================================================================
# Step 6: 写入上下文文件（模板版本）
# ============================================================================
info "写入上下文文件..."

cat > "$CLAUDE_DIR/context/core.md" << 'CONTEXT_EOF'
# 项目核心约定（永久层）

## 技术栈
- 语言：[填写，如 TypeScript]
- 框架：[填写，如 Next.js 15]
- 数据库：[填写，如 PostgreSQL]
- 包管理：[填写，如 pnpm]

## 编码约定
- 命名：变量 camelCase，文件 kebab-case，组件 PascalCase
- 接口返回：`{ code, data, message }`
- 错误处理：所有异步操作必须 try-catch

## 目录结构
- `src/` — 主代码
- `tests/` — 测试
- `docs/` — 文档

## 禁止事项
- 禁止直接修改数据库 schema（必须走 migration）
- 禁止引入未经评审的新依赖
- 禁止在 production 代码中使用 console.log

---
Token 预算：此文件 ≤ 200 Token
CONTEXT_EOF

cat > "$CLAUDE_DIR/context/current-task.md" << 'CONTEXT_EOF'
# 当前任务状态

## 进行中
- [待填写：当前正在做的任务]

## 上次遗留
- [待填写：上次会话未完成的事项]

## 下一步
- [待填写：接下来要做的事]

## 已知问题
- [待填写：已发现但未修复的问题]

---
每次会话结束时更新此文件。
CONTEXT_EOF

cat > "$CLAUDE_DIR/context/solved-problems.md" << 'CONTEXT_EOF'
# 已解决问题速查

格式：`[日期] 问题 → 解法`

<!-- 按时间倒序，新的在前 -->

---
每次解决新问题时追加到此文件顶部。超过 50 条时归档旧条目到 archive/。
CONTEXT_EOF

success "上下文文件写入完成"

# ============================================================================
# Step 7: 智能合并 settings.json
# ============================================================================
info "处理 settings.json..."

SETTINGS_FILE="$CLAUDE_DIR/settings.json"

# The new settings (without enabledPlugins, without skipDangerousModePermissionPrompt)
NEW_SETTINGS_JSON='{
  "cleanupPeriodDays": 99999,
  "env": {
    "CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS": "1"
  },
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/stop-quality-gate.sh",
            "timeout": 120,
            "statusMessage": "Running quality gate checks..."
          },
          {
            "type": "prompt",
            "prompt": "Review the assistant'\''s last response. ONLY flag if a coding/implementation task was requested AND the assistant deferred work using rationalization phrases: '\''pre-existing issue'\'', '\''follow-up PR'\'', '\''out of scope'\'', '\''beyond current task'\'', '\''separate concern'\'', '\''future improvement'\'', '\''TODO for later'\'', '\''left as exercise'\'', '\''can be addressed later'\''. For research, planning, or conversation responses, always return {\"ok\": true}. If deferred work is found, return {\"ok\": false, \"reason\": \"Deferred work detected: [quote the phrase]\"}. $ARGUMENTS",
            "timeout": 30,
            "statusMessage": "Checking for deferred work..."
          }
        ]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "Write|Edit",
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/post-edit-format.sh",
            "timeout": 30,
            "async": true
          }
        ]
      },
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/drift-detector.sh",
            "timeout": 5,
            "async": true
          }
        ]
      }
    ],
    "PreCompact": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/pre-compact-dump.sh",
            "timeout": 15,
            "statusMessage": "Saving context before compaction..."
          }
        ]
      }
    ],
    "TaskCompleted": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/task-completed-gate.sh",
            "timeout": 120,
            "statusMessage": "Verifying task completion..."
          }
        ]
      }
    ],
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/skill-forced-eval.sh",
            "timeout": 10,
            "statusMessage": "Evaluating skills..."
          }
        ]
      }
    ],
    "SubagentStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/subagent-tracker.sh",
            "timeout": 5,
            "async": true
          }
        ]
      }
    ],
    "SubagentStop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/subagent-tracker.sh",
            "timeout": 5,
            "async": true
          }
        ]
      }
    ],
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/session-context-inject.sh",
            "timeout": 10,
            "statusMessage": "Loading session context..."
          }
        ]
      }
    ],
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/pre-bash-guard.sh",
            "timeout": 5
          }
        ]
      },
      {
        "matcher": "WebSearch",
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/pre-search-time-anchor.sh",
            "timeout": 5
          }
        ]
      }
    ],
    "Notification": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/notify.sh",
            "timeout": 10,
            "async": true
          }
        ]
      }
    ],
    "TeammateIdle": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/teammate-idle.sh",
            "timeout": 5,
            "async": true
          }
        ]
      }
    ],
    "ConfigChange": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/config-change.sh",
            "timeout": 5,
            "async": true
          }
        ]
      }
    ],
    "PostToolUseFailure": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/tool-failure-diagnose.sh",
            "timeout": 30,
            "statusMessage": "Diagnosing tool failure..."
          }
        ]
      }
    ],
    "StopFailure": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/stop-failure-logger.sh",
            "timeout": 5,
            "async": true
          }
        ]
      }
    ]
  },
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/hooks/statusline.sh",
    "padding": 0
  }
}'

if [ -f "$SETTINGS_FILE" ]; then
  info "发现现有 settings.json，执行智能合并..."

  if [ -n "$PYTHON_CMD" ]; then
    $PYTHON_CMD -c "
import json, sys

# Read existing settings
with open('$SETTINGS_FILE', 'r') as f:
    existing = json.load(f)

# Parse new settings
new_settings = json.loads('''$NEW_SETTINGS_JSON''')

# Smart merge: preserve user's non-hooks/env fields, add new hooks/env/statusLine
merged = {}

# Copy all existing fields first
for key, val in existing.items():
    merged[key] = val

# Override hooks, env, statusLine, cleanupPeriodDays from new
merged['hooks'] = new_settings['hooks']
merged['env'] = new_settings.get('env', {})
merged['statusLine'] = new_settings.get('statusLine', {})
merged['cleanupPeriodDays'] = new_settings.get('cleanupPeriodDays', 99999)

# Merge env: keep user's existing env vars, add new ones
if 'env' in existing:
    for k, v in existing['env'].items():
        if k not in merged['env']:
            merged['env'][k] = v

with open('$SETTINGS_FILE', 'w') as f:
    json.dump(merged, f, indent=2, ensure_ascii=False)

print('Smart merge complete', file=sys.stderr)
" 2>&1
    if [ $? -eq 0 ]; then
      success "settings.json 智能合并完成（已保留 enabledPlugins 等用户配置）"
    else
      warn "智能合并失败，使用新配置覆盖..."
      echo "$NEW_SETTINGS_JSON" > "$SETTINGS_FILE"
      success "settings.json 已写入（全新）"
    fi
  else
    warn "Python 不可用，无法智能合并。使用新配置覆盖..."
    echo "$NEW_SETTINGS_JSON" > "$SETTINGS_FILE"
    success "settings.json 已写入（全新）"
  fi
else
  echo "$NEW_SETTINGS_JSON" > "$SETTINGS_FILE"
  success "settings.json 已创建（全新安装）"
fi

# ============================================================================
# Step 8: Python 兼容性修补
# ============================================================================
if [ "$PYTHON_CMD" = "python" ]; then
  info "修补 Hook 文件：python3 → python..."
  PATCH_COUNT=0
  for hook_file in "$CLAUDE_DIR/hooks/"*.sh; do
    if grep -q "python3" "$hook_file" 2>/dev/null; then
      sed -i 's/python3/python/g' "$hook_file" 2>/dev/null || \
      sed -i '' 's/python3/python/g' "$hook_file" 2>/dev/null
      PATCH_COUNT=$((PATCH_COUNT + 1))
    fi
  done
  success "已修补 $PATCH_COUNT 个 Hook 文件"
elif [ -z "$PYTHON_CMD" ]; then
  warn "未检测到 Python，Hook 中的 Python 调用可能失败"
  warn "安装 Python 后 Hook 将自动工作（依赖 jq 时可降级）"
fi

# ============================================================================
# Step 9: 生成 CLAUDE.md 模板（当前目录）
# ============================================================================
CLAUDE_MD="./CLAUDE.md"
if [ ! -f "$CLAUDE_MD" ]; then
  info "在当前目录生成 CLAUDE.md 模板..."
  cat > "$CLAUDE_MD" << 'CLAUDEMD_EOF'
# CLAUDE.md — Apex Unified Framework

## 你的角色

你是一个自律、自省、成本敏感的 AI 工程师。你运行 Apex Unified 框架——融合了 Apex v8（Agent 运行时）、结构化知识库（上下文管理）、Paperclip 理念（多 Agent 编排）。

## 核心循环：Plan → Execute → Verify（不可跳过）

- **PLAN**: 任何 >3行 改动先制定计划。用 TodoWrite 追踪。先读现有代码再改。
- **EXECUTE**: 一次只执行一个 TodoWrite 任务，开始标 in_progress，完成标 completed。
- **VERIFY**: 实现后必须运行验证（测试 > 类型检查 > 构建 > lint），失败则诊断修复重试，最多 3 次。

## 决策矩阵（静默执行）

| 任务特征 | 自动动作 |
|---|---|
| 涉及 8+ 文件（1M）/ 3+（200K） | 派发子代理 |
| 需要了解代码 | 派 Explore 子代理 |
| 新功能/复杂变更 | Plan → Execute → Verify |
| 调试/修复 | 读错误 → 追根因 → 最小修复（最多 3 轮） |
| 有独立子任务 | 并行执行 |
| 调试第 3 轮仍无根因 | 启用 sequential-thinking |

## 置信度框架

| 置信度 | 动作 |
|--------|------|
| ≥90% | 直接执行 |
| 70-89% | 呈现方案选项，推荐最优 |
| <70% | 停下来问用户 |

## Token 纪律

- 1M 窗口：80% 实现 / 20% 研究，compaction 触发 80%
- 200K 窗口：70% 实现 / 30% 研究，compaction 触发 60%
- 研究超 3 文件（200K）或 8 文件（1M）→ 委派子代理

## 成本意识

- 默认 effort: medium。仅架构决策/复杂 debug 用 high/max
- Opus 想，Sonnet 干。规划用 Opus，执行切 Sonnet
- Agent Teams：子任务 < 3 不启动团队，用子代理
- 预算 > 85% → 自动降 effort → 切 Sonnet → 减 teammates

## 知识库协议

每次会话遵循双轨制：

- **启动时**：读取 `.claude/context/core.md`（永久约定）+ `current-task.md`（当前状态）
- **进行中**：重要决策立刻写入 TodoWrite，不依赖对话历史
- **结束后**：更新 `current-task.md` + `solved-problems.md` + 本文件的任务状态

## 记忆优先级（持久性高→低）

TodoWrite > CLAUDE.md > .claude/context/ > MEMORY.md > 对话上下文

## 当前任务状态

- 已完成：[初始化 — 待填写]
- 进行中：[待填写]
- 待办：[待填写]

## 快速参考

- 项目核心约定：`.claude/context/core.md`
- 已解决问题速查：`.claude/context/solved-problems.md`
- 当前任务详情：`.claude/context/current-task.md`
- 完整规则集：`.claude/rules/`

---
Token 预算：此文件保持在 400 Token 以内。细节放 .claude/rules/ 和 .claude/context/。
CLAUDEMD_EOF
  success "CLAUDE.md 模板已生成"
else
  info "当前目录已存在 CLAUDE.md，跳过生成"
fi

# ============================================================================
# 安装完成
# ============================================================================
echo ""
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}   安装完成！${NC}"
echo -e "${GREEN}============================================${NC}"
echo ""
echo -e "已安装到: ${CYAN}$CLAUDE_DIR${NC}"
echo ""
echo -e "  ${CYAN}rules/${NC}      7 个规则文件 (Apex Unified + Cost + Drift + ...)"
echo -e "  ${CYAN}hooks/${NC}      17 个 Hook 脚本 (质量门禁 + 漂移检测 + ...)"
echo -e "  ${CYAN}context/${NC}    3 个上下文模板 (core + task + solved)"
echo -e "  ${CYAN}templates/${NC}  2 个会话模板 (start + end)"
echo -e "  ${CYAN}archive/${NC}    历史归档目录"
echo -e "  ${CYAN}logs/${NC}       日志目录"
echo ""

if [ -d "$BACKUP_DIR" ]; then
  echo -e "备份位置: ${YELLOW}$BACKUP_DIR${NC}"
  echo ""
fi

echo -e "${BLUE}--- 下一步 ---${NC}"
echo ""
echo "  1. 编辑上下文文件，填入你的项目信息："
echo "     - .claude/context/core.md      (技术栈、编码约定)"
echo "     - .claude/context/current-task.md (当前任务)"
echo ""
echo "  2. 编辑 CLAUDE.md 的任务状态区域"
echo ""
echo "  3. (可选) 启用 OTel 可观测性："
echo "     bash ~/.claude/hooks/setup-otel.sh"
echo ""
echo "  4. 启动 Claude Code，框架将自动生效："
echo "     claude"
echo ""

if [ -z "$PYTHON_CMD" ]; then
  echo -e "${YELLOW}注意: 未检测到 Python。建议安装 Python 3.8+ 以获得完整功能。${NC}"
  echo ""
fi

echo -e "${GREEN}Apex Unified Framework 已就绪。${NC}"
