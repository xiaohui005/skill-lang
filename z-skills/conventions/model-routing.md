# 模型路由与多模型分工（所有 z-* 技能共用）

本文件是多模型选择的唯一真相源，Claude、Codex 与 Antigravity 共用。各技能正文只引用**角色 Profile**，不散写具体模型名；若与项目 `CLAUDE.md` / `AGENTS.md` 的硬性模型要求冲突，指出差异并遵守项目约束。

## 角色与模型映射

默认推理强度：**GPT-6.3-Astra 核心编码/设计/审查一律使用 `high`**（严禁升 `xhigh` / `max`）；**日常 `git` / `docker` / 发布（`z-deploy`）/ 归档（`archive`）等机械操作允许使用 `GPT-6.2-sol (high)` 或 `GPT-6.3-Astra (medium)`** 以降低单步延迟（严禁用于 `architect`、`deep-coder` 或 `reviewer`）；**Opus 5.5 / Sonnet 5.5 一律使用 `medium`**（严禁升 `high`）；Gemini 4 Neon 按角色在 `high` 与 `low/medium` 间切换。若用户将当前主会话设为表外模型（如 `Gemini 4 Carbon`），如实按实际运行模型汇报，严禁虚报为 `Neon` 或用 `inherit` 派生表外模型充当 `reviewer`。

| 角色 Profile | 适用任务特征 | 首选模型 | 获批备选 | 护栏与禁忌 |
|---|---|---|---|---|
| `architect` | 需求未收敛、命中 `risk_triggers`、跨多端设计、机制裁决、复杂 Patch | **Opus 5.5 (medium)**（业务抽象与规则一致性）<br>**Gemini 4 Neon (high)**（跨多仓大上下文全局设计） | 两者互为备选 | **不派 GPT 系做开放式方案设计**；若用户直接在以 **GPT-6.3-Astra (high)** 为主会话的环境启动 `z-spec`，强制开启减法模式（默认零新增机制，不为推测性边缘时序加列/加锁/加恢复器，关卡 B 逐项对账） |
| `deep-coder` | 命中 `risk_triggers`、核心并发/状态机/事务、跨文件复杂重构、疑难根因定位 | **Opus 5.5 (medium)**（长程多文件一致性与代码品质）<br>**Gemini 4 Neon (high)**（大上下文跨模块复杂实现、高并行效率） | 两者互为备选；**spec 已彻底冻结且边界收敛** 时可选 **GPT-6.3-Astra (high)** | 需求或设计判断未彻底收敛前，不派 GPT 扛复杂实现 |
| `standard-coder` | 规格明确且不复杂的单模块实施、常规 CRUD/前端 UI、契约脚手架、主会话编排、集成 E2E、人审小改、`z-deploy` | **Sonnet 5.5 (medium)**（前端/UI、主会话编排、人审小改、`z-deploy`）<br>**GPT-6.3-Astra (high)**（规格明确且边界收敛的实施包、多步循环、测试扩展） | **Gemini 4 Neon (low/medium)**；日常 `git` / `docker` / `z-deploy` / 归档可用 **GPT-6.2-sol (high)** 或 **GPT-6.3-Astra (medium)** | 派给 GPT 时必附**冻结的机制清单 + 可写文件边界 + 禁改公共主干约束**，禁止自行加复杂度；严禁用旗舰高推理模型盯发布轮询 |
| `scout` | 跨仓只读取证、真实调用方枚举、长日志排查、截图/UI 视觉核对、`archive` 同步文档 | **Gemini 4 Neon (low/medium)**（大上下文 + 高并行工具 + 多模态） | **GPT-6.3-Astra (high)** / **Sonnet 5.5 (medium)**；日常巡检与归档可用 **GPT-6.2-sol (high)** 或 **GPT-6.3-Astra (medium)** | 只读输出带 `文件:行号` 证据，不做设计决策 |
| `reviewer` | `z-spec` 可选规格预审、`z-execute` §收口审查、高风险 PR 审查（只读 spec + diff） | **仅限三家族白名单（强制优先跨家族）**：<br>• Gemini 系写 → **Opus 5.5 (medium)** 或 **GPT-6.3-Astra (high)** 审<br>• Claude 系写 → **GPT-6.3-Astra (high)** 或 **Gemini 4 Neon (high)** 审<br>• GPT 系写 → **Opus 5.5 (medium)** 或 **Gemini 4 Neon (high)** 审 | **先跨家族互备，双跨家族通道均实测故障才退同家族白名单**（如 Gemini 写时 `claude` 503 须先切 `codex` `gpt-6.3-astra`；GPT 写时 `claude` 503 须先切 `agy` `gemini-4-neon-high`） | **严禁 `Carbon`、`Hydrogen`、`gpt-6-luna`、`GPT-6.2-sol` 或 `GPT-6.3-Astra (medium)` 等非白名单或降档模型做审查**，且 **Opus 5.5 禁升 `high`、GPT-6.3-Astra 禁升 `xhigh`/`max`**；严守 `mechanism-gate.md` **减法优先**：发现自研复杂结构有死锁/panic/顺序隐患时，要求砍回最轻实现或框架默认行为，禁止要求在冗余结构上叠 `recover()` / 重写底层拦截器 |

## 阶段默认路由速查

| 技能与阶段 | 默认角色 | 升级 / 降级条件 |
|---|---|---|
| `z-init` 存量项目重整 | 第 1 步取证 → `scout`；第 2–4 步收口 → `standard-coder` | 跨多仓复杂规则冲突裁决 → `architect` |
| `z-explore` 调研 / 入口枚举 | `scout` | 深度架构合理性评估或高风险 PR 审查 → `architect` / `reviewer` |
| `z-spec` 第 1 步取证 | 单模块自读；跨仓/≥ 5 文件派 `scout` | 隔离原始源码，避免撑爆设计主上下文 |
| `z-spec` 第 2–5 步设计 | 复杂或命中 `risk_triggers` → `architect`；单模块小改 → `standard-coder` | 不为单处小改启用旗舰模型 |
| `z-spec` 第 6 步预审 / 归档 | 预审 → `reviewer`；归档 → `scout` / `standard-coder` | 预审仅任务 ≥ 5 或命中 `risk_triggers` 触发；归档在 GPT 侧优先用 `GPT-6.2-sol (high)` 或 `GPT-6.3-Astra (medium)` |
| `z-execute` 编排 / E2E / 人审 | `standard-coder` | 人审改规则或契约（§9 `change`）→ 交回 `architect`；UI 视觉对比可借 `scout` |
| `z-execute` 工作包 / 收口审查 | 常规包 → `standard-coder`；核心复杂包 → `deep-coder`；收口 → `reviewer` | 命中 `risk_triggers` 或常规模型写核心逻辑，收口优先跨家族 `reviewer` |
| `z-debug` 排障 | 复现与翻日志 → `scout` / `standard-coder`；复杂根因 → `deep-coder` | 常规模型验证 1–2 次仍未定位根因，立即升级 `deep-coder` |
| `z-deploy` 发布 | `standard-coder` / `scout` | 日常 `git` / `docker` / 发布轮询在 GPT 侧优先用 `GPT-6.2-sol (high)` 或 `GPT-6.3-Astra (medium)`，全程不升级旗舰高推理模型 |

## 委派经济阈值

独立上下文有冷启动交接成本，只在收益大于交接成本时派发或切换：

- **不跨模型委派**：预计改动 ≤ 2 个文件、单处小修、单步契约/迁移生成，或强依赖未落盘对话上下文的临时调整 → 当前会话直接做。
- **高回报拐点（优先派发或切会话）**：
  1. 跨仓或 ≥ 5 个文件的只读取证 → 派 `scout`，压缩成带 `文件:行号` 的摘要回传主会话；
  2. 契约已冻结、可写文件无重叠的实质独立工作包 → 按复杂度派 `deep-coder` 或 `standard-coder`；
  3. 阶段边界（`z-spec` 落盘定稿、`z-execute` 进入收口审查、验收完成进入 `z-deploy`）及长会话上下文攀升高位（如 > ~120k）→ **主动提示新开会话或 `/compact` 截断长历史并切换适配模型/档位**，避免高上下文把单步推理延迟翻倍；
  4. 命中 `risk_triggers`、跨多端或由常规模型编写核心代码 → 派跨家族 `reviewer` 做只读收口审查。

## 多宿主通道优先级与映射

按当前运行环境能力从上到下选用，不因某一通道不支持特定模型名就放弃委派：

1. **同生态原生子代理**（零额外授权，快）：
   - **Antigravity**（`invoke_subagent` / `run_workflow`，并发写配 `Workspace="share"`）：`flash` 实测为 `Gemini 4 Hydrogen (High)`，`pro` 实测为 `Hydrogen (XHigh)`（非 `Neon`），`inherit` 继承父会话当前模型。因此 `standard-coder` / `scout` → `flash`（或 `flash_lite`）；需启用 `Gemini 4 Neon (High)` 承担核心 `deep-coder` 或末位同家族备选 `reviewer` 时，**仅限父会话本身确为 `Neon (High)` 时传 `Model="inherit"`**（若父会话为 `Carbon` 等表外模型，严禁用 `inherit` 充当 `reviewer`，须调跨家族 `claude`/`codex` CLI 或 `agy --model gemini-4-neon-high`）；**同构前端与常规 UI 包一律归 `standard-coder` 派 `flash`，禁止并发套多个 `inherit` 重模型**。
   - **Claude Code / Desktop**（原生 `Agent`）：`architect` / `deep-coder` / `reviewer` → `opus`；`standard-coder` → `sonnet`；`scout` → `sonnet` / `haiku`。
   - **Codex Desktop / CLI**（原生 `spawn_agent`）：`deep-coder` / 核心实施包 → `model="gpt-6.3-astra", reasoning_effort="high"`（或网关连通时的 `claude-sonnet-5-5` `medium`）；日常 `git` / `docker` / 发布（`z-deploy`）/ 归档（`archive`）/ 简单只读巡检 → 允许 `model="gpt-6.2-sol", reasoning_effort="high"` 或 `model="gpt-6.3-astra", reasoning_effort="medium"`；**严禁静默改派 `gpt-6-luna` 等表外轻量模型**；派发实施子代理必须设 **`fork_turns="none"`** 仅传关卡 B 已确认的冻结规格、可写文件与禁改公共主干边界，**严禁全历史 fork** 把设计期未确认的发散推演传染给执行子代理。
2. **显式跨模型原生通道**：
   - **Antigravity `/swarm`**：仅在用户显式启用 `/swarm` 时使用，通过 `swarm(action="add", model="<具体模型>", workspace="share")` 精确绑定模型。
   - **Claude Desktop 顶层会话**：使用原生跨会话工具（如 `start_session` + `get_session`）显式指定模型与推理强度。
3. **无头 CLI 跨厂商通道**（`claude` CLI / `codex` CLI / `agy` CLI）：
   - 用于普通桌面会话需要**跨厂商调用**且原生通道不支持时。
   - **显式模型与推理强度传参**：
     - Claude CLI：`claude -p --model <claude-opus-5-5|claude-sonnet-5-5> --effort medium ... -- "<任务包提示>"`（严禁写 `claude-opus-4-6` 等过期模型名）。**快速熔断与防假死**：调用前**必须用 HTTP 直连 `$ANTHROPIC_BASE_URL/v1/messages` 做一次 `≤ 8s` 的 1-token 连通性快检**（严禁用不带硬超时的 `claude -p "reply OK"` 做快检，会撞内部 10 次退避挂死数分钟；同一会话已实测 `503 auth_*` 时直接切另一跨家族通道 `codex`）；连通正常时，先将 `spec` 路径与各仓 `git diff` 摘要写入临时简报文件，再加 `--allowedTools "Read,Glob,Grep" --output-format stream-json --verbose` 并给足超时（≥ 240s）。
     - Codex CLI（跨家族只读审查 + 冻结实施包双模式）：
       - **跨家族只读审查**（仅限 `gpt-6.3-astra` `high`）：先将 `spec` 路径、Patch 路径与待审文件/diff 摘要写入 `<审查简报.md>`，执行 `codex exec -C <项目根> -m gpt-6.3-astra -c 'model_reasoning_effort="high"' -s read-only --ephemeral --skip-git-repo-check -o <评审输出.md> - < <审查简报.md>`（给足超时 ≥ 240s，严格 `-s read-only` 零文件改动）。
       - **规格冻结实施包**：`codex exec -C <项目根> -m gpt-6.3-astra -c 'model_reasoning_effort="high"' --sandbox workspace-write "<任务包提示>"`。
     - Antigravity CLI（Claude / Codex（GPT）及表外模型会话跨家族调 `Gemini 4 Neon (high)` 只读审查专用，**严禁误探未配置的 `gemini` CLI**）：`agy --model gemini-4-neon-high --mode plan --add-dir ~/.z-skills --add-dir <简报目录> --print-timeout 240s -p "<只读审查提示>"`（注意 `agy` 的 `-p` 是字符串参数，**必须紧跟提示文本放在末尾**，前面不可插 `--model`）。
     - **无头只读 CLI 自包含审查包与额度熔断**：调用无头只读 CLI（尤其 `agy --mode plan`）评审时，**严禁在 Prompt 中要求其执行任何 `git`/`rg`/shell 命令**（无头规划模式会自动拒绝 `command` 权限）；主控必须预先在 `--add-dir <简报目录>` 内落盘 `brief.md` + 裁剪后的 `change.diff`（剔除自动生成文件；超过 ~1,000 行按核心逻辑与机械改造分片）**+ 关键调用方/被调用方的 grep 摘录**，避免评审模型无 `grep` 能力时盲目 `read_file` 撞超时。任意无头 CLI 实测返回 `429 RESOURCE_EXHAUSTED`、额度耗尽、认证或模型不可用时，**本会话内立即熔断该通道**不再重复重试，直接切换下一可用跨家族通道。
   - **仅限两类高价值无头任务**：① 跨家族只读审查（仅限 `Opus 5.5 (medium)` / `GPT-6.3-Astra (high)` / `Gemini 4 Neon (high)`，强制只读模式，零文件冲突）；② 规格已冻结且可写文件隔离（或 `git worktree` 隔离）的实质工作包。
   - 不用于交互式 `z-spec` 澄清，也不用于小改（避免沙箱审批与冷启动开销大于收益）。
4. **阶段交接手切提示**：以上通道均不适用或被当前沙箱/权限阻断时，在阶段边界输出 **1 行切换建议**（目标模型 + 下一步可直接执行的入口），不阻塞流程。

## 核验、获批备选与诚实汇报

- **先核验再执行**：通过显式模型通道或 CLI 派发时，实际写入前须核验通道认证与运行时报告的模型/推理强度；父会话模型或参数被接受不等于已命中路由。**探测与调用无头 CLI 必须优先使用 `command -v <cli>` 解析当前 `PATH` 置顶入口（如本机 `agy` 必须走 `~/.config/agy-proxy/bin/agy` 代理包装器，严禁绕过 `PATH` 直接调裸 `~/.local/bin/agy`）**；仅当受限沙箱内 `command -v` 返回空时，不得直接判定未装 CLI，须按 `~/.config/agy-proxy/bin`、`~/.local/bin`、`/opt/homebrew/bin` 顺序在获批权限下兜底核验（**收口审查必须先测跨家族 CLI，单一跨家族通道故障时必须继续尝试另一跨家族获批通道，未把跨家族白名单通道全部实测失败前，严禁直接降级为同家族子代理自审**）。CLI 报认证失败、模型不支持或沙箱无网，只代表该通道不可用，不得误报成模型全局不可用。
- **获批备选自动切换与模型诚实性**：首选模型或通道不可用时，允许按上表「获批备选」顺延切换，**必须在进度项（`工作包 — 负责人（实际模型/档位）`）和交付汇报中如实写明运行时实际执行模型与切换原因，严禁把 `Carbon` / `Hydrogen` 等实跑模型虚报为 `Neon`**。当所有跨家族通道均实测失败而降级同家族白名单独立上下文兜底审查时，必须在 spec 检查项与交付汇报中**显式标注「跨家族通道不可用（原因），同家族独立上下文兜底」**，严禁笼统勾选“独立/跨家族审查通过”；若同一审查子代理在连续人审修改中被复用 `≥ 4` 轮，终审签字前必须新开 `fork_turns="none"` 的干净上下文复核。
- **未授权不静默改派**：表外模型或全部备选均不可用时，不静默改派；如实说明原因，由主会话接手或请用户指定。无论谁完成子包，主会话仍负责在合并后的代码上跑完整 §8 E2E。
