# 归档：功能完成后同步平台文档

触发：代码已合入并验证（最好已上线），用户要求归档。**禁止未发先归档**：归档前必查关联业务仓 `git status --short`——若本 spec（含编码期增量 Patch 变更）仍有未提交或因工作区冲突暂缓发布的代码留在工作区，严禁提前将 spec 标为 `Implemented` 或在 `INDEX.md`/状态段混记未落地变更，须等合流验证发布后再归档（明确分期上线且二期另行排期的，须先在 spec 清晰划清已落地批次边界）。归档属大上下文事实同步，按 `../conventions/model-routing.md` 使用 `scout` 或 `standard-coder` 完成，无需启用旗舰推理模型。

## 步骤

0. **先判轻重档（不再一律派子代理）**：
   - **轻量归档（默认：无新表、无新对外接口、触达平台文档 ≤ 3 份）**：**不派子代理**（省去冷启动重读规范、交接与二次复查），直接在当前低水位会话或新开轻档会话用 1 条 `git log --stat` 核对最终提交，批量更新 `spec.md` 状态、`INDEX.md` 及目标架构文档的增量事实行。
   - **重型归档（跨 ≥ 3 个端、新增独立架构模块或长链路文档）**：若当前处于重推理主会话且宿主支持子代理，**按 `model-routing.md` 显式派轻档 `scout` 子代理**（如 Codex 显式传 `gpt-6.3-astra (medium)` 或 `gpt-6.2-sol (high)`）执行步骤 1–6；任务单直接给出本次最终 commit range（`git diff --stat A..B`）与目标文档路径，**子代理免重读 `habits.md`、`mechanism-gate.md`、`model-routing.md` 与未改动源码**，主会话只核对最终 `git diff` 并汇报；不支持子代理时在首行附 1 行切换轻档提示。
1. 在 `docs/dev-spec/spec/INDEX.md` 找到 spec，读取 `spec.md`、`patches/` 与 §9 Deltas（与本次最终 commit range 合并一次核对，不逐行考古未改动源码）。
2. 对比 spec 与最终代码 diff：新增了 spec 未预见的表 / 字段 / 接口 / 异步任务吗？契约被改了吗？重大偏差记入受影响架构文档的「关键决策」。
3. 按 §7 的 `docs` 任务**增量更新**架构文档（只写**已实现并验证**的事实，引用最终代码路径和本 spec）：
   - `docs/dev-spec/ARCHITECTURE.md`：主入口，维护全栈拓扑 + 模块定位矩阵 + 业务流程矩阵 + 事实归属矩阵 + 全局约束 + 端文档链接。
   - `docs/dev-spec/architecture/{端}.md`：按端 / 运行面切分的开发索引（运行方式、数据与状态归属、Technical Flows + Business Workflows、开发方式）。不搬运函数逻辑、完整 schema、字段清单。
   - 动到哪个文档就把它的 `last_verified` 改为今天。
   - **严禁借单次需求归档顺手整章重写旧结构架构文档或全量重校历史行号**；旧架构文档结构重整或超 300 行拆分单独立项按需整理，不绑架每次需求归档。
   - 仅当本次新增跨 ≥ 3 个端或含 ≥ 2 个异步段的新核心长链路时，才按 `../assets/cross-platform-flow-template.md` 建 `architecture/cross-platform-flows/{flow}.md`，并与主入口、端文档双向链接。
4. INDEX.md 中状态改为 `Implemented`；INDEX 只记生命周期，不写方案内容。
5. 在 `docs/dev-debug/` 下找 frontmatter `related_spec` 指向本 spec 的复盘，回填到 spec 的 `related_bugs`。
6. **常驻入口防腐化检查**：若本次变更改变了模块拆分、部署形态、核心中间件、构建/测试门禁命令或目录依赖边界，同步核查并更新仓库根 `AGENTS.md`，防止常驻 AI 入口文档再次滞后于真实代码。

## 检查

- 未涉及的章节没有被改动
- 仍然生效的旧事实没有被压缩成"详见 legacy"
- 架构文档写的是"是什么、在哪、怎么流转"，不是代码讲解
