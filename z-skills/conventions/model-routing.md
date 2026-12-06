# 模型路由与多模型分工（所有 z-* 技能共用）

本文件是多模型选择的唯一真相源，Claude、Codex 与 Antigravity 共用。各技能正文只引用**角色 Profile**，不散写具体模型名；若与项目 `CLAUDE.md` / `AGENTS.md` 的硬性模型要求冲突，指出差异并遵守项目约束。

## 角色与模型映射

默认推理强度：**GPT-6.2-sol / GPT-6.2-Astra 一律使用 `high`**；**Opus 5.5 / Sonnet 5.5 一律使用 `medium`**；Gemini 4 Neon 按角色在 `high` 与 `low/medium` 间切换。

| 角色 Profile | 适用任务特征 | 首选模型 | 获批备选 | 护栏与禁忌 |
|---|---|---|---|---|
| `architect` | 需求未收敛、命中 `risk_triggers`、跨多端设计、机制裁决、复杂 Patch | **Opus 5.5 (medium)**（业务抽象与规则一致性）<br>**Gemini 4 Neon (high)**（跨多仓大上下文全局设计） | 两者互为备选 | **不派 GPT 系做开放式方案设计**（避免过度思考引入多余事务、锁或抽象） |
| `deep-coder` | 命中 `risk_triggers`、核心并发/状态机/事务、跨文件复杂重构、疑难根因定位 | **Opus 5.5 (medium)**（长程多文件一致性与代码品质）<br>**Gemini 4 Neon (high)**（大上下文跨模块复杂实现、高并行效率） | 两者互为备选；仅当 **spec 已彻底冻结且边界收敛** 时，可用 **GPT-6.2-Astra (high)** | 需求或设计判断未彻底收敛前，不派 GPT 扛复杂实现 |
| `standard-coder` | 规格明确且不复杂的单模块实施、常规 CRUD/前端 UI、契约脚手架、主会话编排、集成 E2E、人审小改、`z-deploy` | **Sonnet 5.5 (medium)**（前端/UI、主会话编排、人审小改、`z-deploy`）<br>**GPT-6.2-sol (high)**（规格明确、不复杂的后端任务、多步循环、测试扩展） | **Gemini 4 Neon (low/medium)**；明确任务且配额宽裕时可用 **GPT-6.2-Astra (high)** | 派给 GPT 时必附**冻结的机制清单 + 可写文件边界**，禁止自行加复杂度；严禁用旗舰高推理模型盯发布轮询 |
| `scout` | 跨仓只读取证、真实调用方枚举、长日志排查、截图/UI 视觉核对、`archive` 同步文档 | **Gemini 4 Neon (low/medium)**（大上下文 + 高并行工具 + 多模态） | **GPT-6.2-sol (high)** / **Sonnet 5.5 (medium)** | 只读输出带 `文件:行号` 证据，不做设计决策 |
| `reviewer` | `z-spec` 可选规格预审、`z-execute` §收口审查、高风险 PR 审查（只读 spec + diff） | **仅限 Opus 5.5 (medium) / Gemini 4 Neon (high)**（优先跨家族）：<br>• Claude 写 → **Gemini 4 Neon (high)** 审<br>• Neon / GPT 写 → **Opus 5.5 (medium)** 审 | 两者互为备选 | **代码与规格审查禁止指派 GPT 系**（避免在低频/后台场景过度推演并发边角导致反复阻塞）；仍须严守 `mechanism-gate.md`，禁止以“为了稳妥”要求加清单外机制 |

## 阶段默认路由速查

| 技能与阶段 | 默认角色 | 升级 / 降级条件 |
|---|---|---|
| `z-init` 存量项目重整 | 第 1 步取证 → `scout`；第 2–4 步收口 → `standard-coder` | 跨多仓复杂规则冲突裁决 → `architect` |
| `z-explore` 调研 / 入口枚举 | `scout` | 深度架构合理性评估或高风险 PR 审查 → `architect` / `reviewer` |
| `z-spec` 第 1 步取证 | 单模块自读；跨仓/≥ 5 文件派 `scout` | 隔离原始源码，避免撑爆设计主上下文 |
| `z-spec` 第 2–5 步设计 | 复杂或命中 `risk_triggers` → `architect`；单模块小改 → `standard-coder` | 不为单处小改启用旗舰模型 |
| `z-spec` 第 6 步预审 / 归档 | 预审 → `reviewer`；归档 → `scout` / `standard-coder` | 预审仅任务 ≥ 5 或命中 `risk_triggers` 触发 |
| `z-execute` 编排 / E2E / 人审 | `standard-coder` | 人审改规则或契约（§9 `change`）→ 交回 `architect`；UI 视觉对比可借 `scout` |
| `z-execute` 工作包 / 收口审查 | 常规包 → `standard-coder`；核心复杂包 → `deep-coder`；收口 → `reviewer` | 命中 `risk_triggers` 或常规模型写核心逻辑，收口优先跨家族 `reviewer` |
| `z-debug` 排障 | 复现与翻日志 → `scout` / `standard-coder`；复杂根因 → `deep-coder` | 常规模型验证 1–2 次仍未定位根因，立即升级 `deep-coder` |
| `z-deploy` 发布 | `standard-coder` / `scout` | 全程不升级旗舰高推理模型 |

## 委派经济阈值

独立上下文有冷启动交接成本，只在收益大于交接成本时派发或切换：

- **不跨模型委派**：预计改动 ≤ 2 个文件、单处小修、单步契约/迁移生成，或强依赖未落盘对话上下文的临时调整 → 当前会话直接做。
- **高回报拐点（优先派发或切会话）**：
  1. 跨仓或 ≥ 5 个文件的只读取证 → 派 `scout`，压缩成带 `文件:行号` 的摘要回传主会话；
  2. 契约已冻结、可写文件无重叠的实质独立工作包 → 按复杂度派 `deep-coder` 或 `standard-coder`；
  3. 阶段边界（`z-spec` 落盘定稿、`z-execute` 进入收口审查、进入 `z-deploy`）→ 提示切模型或新开会话截断长历史；
  4. 命中 `risk_triggers`、跨多端或由常规模型编写核心代码 → 派跨家族 `reviewer` 做只读收口审查。

## 多宿主通道优先级与映射

按当前运行环境能力从上到下选用，不因某一通道不支持特定模型名就放弃委派：

1. **同生态原生子代理**（零额外授权，快）：
   - **Antigravity**（`invoke_subagent` / `run_workflow`，并发写配 `Workspace="share"`）：`architect` / `deep-coder` / `reviewer` → `pro`（或 `inherit`）；`standard-coder` → `flash`；`scout` → `flash` / `flash_lite`。
   - **Claude Code / Desktop**（原生 `Agent`）：`architect` / `deep-coder` / `reviewer` → `opus`；`standard-coder` → `sonnet`；`scout` → `sonnet` / `haiku`。
2. **显式跨模型原生通道**：
   - **Antigravity `/swarm`**：仅在用户显式启用 `/swarm` 时使用，通过 `swarm(action="add", model="<具体模型>", workspace="share")` 精确绑定模型。
   - **Claude Desktop 顶层会话**：使用原生跨会话工具（如 `start_session` + `get_session`）显式指定模型与推理强度。
3. **无头 CLI 跨厂商通道**（`claude` CLI / `codex` CLI / `agy` CLI）：
   - 用于普通桌面会话需要**跨厂商调用**且原生通道不支持时。
   - **显式模型与推理强度传参**：
     - Claude CLI：`claude -p --model <claude-opus-5-5|claude-sonnet-5-5> --effort medium ... -- "<任务包提示>"`。**只读审查防假死**：主会话先将 `spec` 路径与各仓 `git diff` 摘要/文件路径写入临时简报文件，再派 `claude-opus-5-5` 加 `--allowedTools "Read,Glob,Grep" --output-format stream-json --verbose`（或重定向进度日志）并给足超时（≥ 240s），避免全缓冲无 stdout 被误杀。
     - Codex CLI：`codex exec -C <项目根> -m <gpt-6.2-sol|gpt-6.2-astra> -c model_reasoning_effort="high" --sandbox workspace-write "<任务包提示>"`（**仅用于规格冻结的实施包，不用于代码/规格审查**）
   - **仅限两类高价值无头任务**：① 跨家族只读审查（仅限 Opus 5.5 / Gemini 4 Neon，强制只读模式，零文件冲突）；② 规格已冻结且可写文件隔离（或 `git worktree` 隔离）的实质工作包。
   - 不用于交互式 `z-spec` 澄清，也不用于小改（避免沙箱审批与冷启动开销大于收益）。
4. **阶段交接手切提示**：以上通道均不适用或被当前沙箱/权限阻断时，在阶段边界输出 **1 行切换建议**（目标模型 + 下一步可直接执行的入口），不阻塞流程。

## 核验、获批备选与诚实汇报

- **先核验再执行**：通过显式模型通道或 CLI 派发时，实际写入前须核验通道认证与运行时报告的模型/推理强度；父会话模型或参数被接受不等于已命中路由。**在带沙箱的宿主中，不得仅凭受限沙箱内的 `which` / `command -v` 返回空就判定本机未装 CLI**（探测与调用无头 CLI 须包含 `~/.local/bin`、`/opt/homebrew/bin` 等标准路径并在获批权限下核验）。CLI 报认证失败、模型不支持或沙箱无网，只代表该通道不可用，不得误报成模型全局不可用。
- **获批备选自动切换**：首选模型或通道不可用时，允许按上表「获批备选」顺延切换，**必须在进度项（`工作包 — 负责人（实际模型/档位）`）和交付汇报中写明实际执行模型与切换原因**。
- **未授权不静默改派**：表外模型或全部备选均不可用时，不静默改派；如实说明原因，由主会话接手或请用户指定。无论谁完成子包，主会话仍负责在合并后的代码上跑完整 §8 E2E。
