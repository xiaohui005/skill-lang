# 归档：功能完成后同步平台文档

触发：代码已合入并验证（最好已上线），用户要求归档。**禁止未发先归档**：归档前必查关联业务仓 `git status --short`——若本 spec（含中途追补的附属功能或 UI 改版）仍有未提交或因工作区冲突暂缓发布的代码留在工作区，严禁提前将 spec 标为 `Implemented` 或在 `INDEX.md`/状态段混记未落地变更，须等合流验证发布后再归档（明确分期上线且二期另行排期的，须先在 spec 清晰划清已落地批次边界）。归档属大上下文事实同步，按 `../conventions/model-routing.md` 使用 `scout` 或 `standard-coder` 完成，无需启用旗舰推理模型。

## 步骤

0. **模型降档（先执行）**：若当前处于重推理主会话且运行环境支持子代理，**直接派 `scout` 轻子代理（`flash` / `sonnet`）执行步骤 1–5**，主会话只核对最终 `git diff` 并汇报；不支持子代理时先在首行附 1 行切换轻模型提示。
1. 在 `docs/dev-spec/spec/INDEX.md` 找到 spec，读 spec.md 全文、`patches/`、§9 Deltas。
2. 对比 spec 与最终代码：新增了 spec 未预见的表 / 字段 / 接口 / 异步任务吗？契约被改了吗？重大偏差记入受影响架构文档的「关键决策」。
3. 按 §7 的 `docs` 任务更新架构文档（只写**已实现并验证**的事实，引用最终代码路径和本 spec）：
   - `docs/dev-spec/ARCHITECTURE.md`：主入口，维护全栈拓扑 + 模块定位矩阵 + 业务流程矩阵 + 事实归属矩阵 + 全局约束 + 端文档链接。
   - `docs/dev-spec/architecture/{端}.md`：按端 / 运行面切分的开发索引（运行方式、数据与状态归属、Technical Flows + Business Workflows、开发方式）。不搬运函数逻辑、完整 schema、字段清单。
   - 动到哪个文档就把它的 `last_verified` 改为今天。
   - 本次触达的端文档若仍是旧结构，按 `../assets/architecture-chapter-template.md` 整章重写。
   - 端文档超过 300 行时按领域拆为 `{端}-{领域}.md`，原文件退化为索引。
   - 跨 ≥ 3 个端或含 ≥ 2 个异步段的长链路，用 `../assets/cross-platform-flow-template.md` 建 `architecture/cross-platform-flows/{flow}.md`，并与主入口、端文档双向链接。
4. INDEX.md 中状态改为 `Implemented`；INDEX 只记生命周期，不写方案内容。
5. 在 `docs/dev-debug/` 下找 frontmatter `related_spec` 指向本 spec 的复盘，回填到 spec 的 `related_bugs`。
6. **常驻入口防腐化检查**：若本次变更改变了模块拆分、部署形态、核心中间件、构建/测试门禁命令或目录依赖边界，同步核查并更新仓库根 `AGENTS.md`，防止常驻 AI 入口文档再次滞后于真实代码。

## 检查

- 未涉及的章节没有被改动
- 仍然生效的旧事实没有被压缩成"详见 legacy"
- 架构文档写的是"是什么、在哪、怎么流转"，不是代码讲解
