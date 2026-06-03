# Apex Unified Framework

> A drop-in protocol pack for **Claude Code** that makes the agent self-disciplined, self-correcting, and cost-aware — via cognitive rules (`rules/`) plus enforcement hooks. One-command install.

**English TL;DR:** Apex layers a decision matrix, a Plan→Execute→Verify loop, drift detection, a quality gate, and cost controls onto Claude Code. Install with `bash apex-install.sh` (self-contained, no dependencies). The Markdown files under `rules/` are the human-readable source of the protocol; `apex-install.sh` embeds the same content and writes it into `~/.claude/`. Prefer not to touch config? Paste `apex-prompt-guide.md` into Claude Code instead.

---

融合 Apex v8（Agent 运行时）+ 知识库双轨制（上下文管理）+ Paperclip 理念（多 Agent 编排）的一键安装包。

**让你的 Claude Code 智能体自律、自省、成本敏感。**

> 📂 仓库里的 `rules/` 是协议的**可读源文件**；`apex-install.sh` 内嵌了同样内容，安装时写入 `~/.claude/rules/`。改协议时请同步两边。

## 它解决什么问题

AI 写代码最容易犯 5 个毛病：

| 毛病 | Apex 怎么治 |
|------|------------|
| 写着写着跑偏 | 漂移检测器，20 轮内 80% 在读不写 → 自动提醒 |
| 出了错就死磕 | 错误诊断器，同类失败 3 次 → 强制换策略 |
| 做完了不检查 | 质量门禁，tsc/lint 不过不让停 |
| 花了多少钱不知道 | 成本意识，Opus 规划 + Sonnet 执行，自动降级 |
| 关掉窗口什么都忘 | 知识库双轨制，会话结束 3 分钟 SOP 存档 |

## 三种使用方式

### 方式一：一键安装脚本（推荐）

```bash
bash apex-install.sh
```

脚本自包含所有文件，运行后自动：
- 备份现有配置
- 生成完整目录结构
- 智能融合 settings.json（保留你已有的插件配置）
- 自动适配 python 路径

### 方式二：解压安装

```bash
tar -xzf apex-unified-share.tar.gz
cd apex-unified-share
bash install.sh
```

### 方式三：Prompt 教程

把 `apex-prompt-guide.md` 的内容粘贴给 Claude Code，AI 会自行理解并应用框架协议。适合不想改配置文件、只想让 AI 按规矩干活的人。

## 安装后的目录结构

```
~/.claude/
├── rules/                    ← 认知层（7 个规则）
│   ├── apex-unified.md       ← 主文件（决策矩阵、核心协议）
│   ├── knowledge-management.md ← 知识库双轨制
│   ├── output-and-search.md  ← 输出纪律 + 搜索锚定
│   ├── cost-control.md       ← 成本模型
│   ├── drift-detection.md    ← 漂移检测
│   ├── observability.md      ← OTel 可观测性
│   └── scheduled-autonomy.md ← 定时自治
│
├── hooks/                    ← 执行层（17 个脚本）
│   ├── stop-quality-gate.sh  ← 质量门禁
│   ├── pre-bash-guard.sh     ← Git 防火墙
│   ├── drift-detector.sh     ← 漂移统计检测
│   ├── tool-failure-diagnose.sh ← 错误诊断
│   └── ... 其他 13 个
│
├── context/                  ← 知识库
│   ├── core.md               ← 永久约定
│   ├── current-task.md       ← 当前任务
│   └── solved-problems.md    ← 问题速查
│
├── templates/                ← 会话模板
└── settings.json             ← Hook 事件配置
```

## 安装后做什么

1. **编辑 `~/.claude/context/core.md`** — 填入你的项目技术栈和约定
2. **编辑 `CLAUDE.md`**（项目根目录）— 填入当前任务状态
3. **启动新会话** — 框架自动加载，开始干活

## 核心协议速览

### 决策矩阵（静默执行）
每个任务自动分类：简单直接做，复杂先规划再做，大任务拆并行。

### Plan → Execute → Verify（不可跳过）
任何 >3 行改动先制定计划 → 一次执行一个任务 → 完成后必须验证。

### 置信度框架
- ≥90%：直接执行
- 70-89%：给方案选项，推荐最优
- <70%：停下来问你

### 知识库 SOP
每次会话结束花 3 分钟：
1. 解决了什么 → `solved-problems.md`
2. 新约定 → `core.md`
3. 当前状态 → `current-task.md`

## Hook 事件清单

| 事件 | 作用 |
|------|------|
| Stop | 质量门禁（tsc/lint）+ 反合理化检测 |
| PostToolUse | 自动格式化 + 漂移检测 |
| PreToolUse/Bash | Git 防火墙（拦截 force push、rm -rf） |
| PreToolUse/WebSearch | 搜索时间锚定（自动加当前年份） |
| TaskCompleted | 强制测试验证 |
| PostToolUseFailure | 错误诊断 + 3 次踩刹车 |
| SessionStart | 注入 git 上下文 |
| 其他 | 桌面通知、Agent 追踪、配置审计... |

## Windows 用户

脚本自动检测 python 兼容性。如果 hooks 不生效，把 settings.json 里的 `"bash"` 改为 `"C:/PROGRA~1/Git/bin/bash.exe"`。

## 可选：OTel 可观测性

```bash
bash ~/.claude/hooks/setup-otel.sh
```

## 许可

自由使用、修改、分享。
