# SRE 跨技术栈知识库

## 介绍

本知识库面向 Docker / Kubernetes / CI/CD（GitLab CI 等）与可观测性共享的 SRE 流程性内容（不是各技术栈的编码规范）。
适用：跨容器、编排与流水线通用的 rollback / SLO / 危险信号 / 影响面 / dry-run 等流程纪律。
不适用：单技术栈编码红线（去对应 `../{tech}/red-lines.md`）。

## 文件清单（本知识库实际产出的文件）

| 文件 | 内容 | 强 trigger |
|---|---|---|
| red-lines.md | 跨技术栈流程红线（#5/#6/#7/#9/#10/#11 + v3 流程 #8/#9）| 5 个 SRE 技术栈 spec / execute / review 必读 |
| anti-views.md | 反方视角清单（reviewer 必跑） | review 审查 必读 |
| critical-escalation.md | Critical 升级链 / 上抛规则 | review / debug 必读 |
| danger-signals.md | 危险信号清单（自我合理化 / 跳过 dry-run / 等） | spec / execute / review 必读 |
| incident-response.md | 故障响应流程 | debug 排查 必读 |
| monitoring-check.md | 监控变更校验清单（SLO / alert / receiver / runbook） | execute 涉及监控变更 必读 |
| prerequisites.md | 前置检查清单（dry-run / rollback drill / 影响面） | spec / execute 必读 |
| rollback-drill.md | Rollback drill 流程 + 真实演练标准 | execute 必读 |
| rollback-strategies.md | Rollback 策略矩阵（K8s / Helm / DB / CI） | execute 必读 |
| blast-radius.md | 影响面（流量 / 数据 / 受众）评估 | spec 决策 必读 |
| db-migration.md | DB 迁移流程（双写 / 灰度 / 回滚） | execute 涉及迁移 必读 |
| release-process.md | 发布流程（金丝雀 / 蓝绿 / 滚动） | execute 涉及发布 必读 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| z-spec 决策 | red-lines.md + blast-radius.md + prerequisites.md | rollback-strategies.md |
| z-execute 编码 | red-lines.md + prerequisites.md + rollback-drill.md | release-process.md / db-migration.md / monitoring-check.md |
| z-execute 涉及 Lite | red-lines.md（红线 #6）+ prerequisites.md | / |
| dev-review 审查 | anti-views.md + red-lines.md + danger-signals.md | critical-escalation.md |
| z-debug bug | incident-response.md + danger-signals.md | critical-escalation.md |
| z-explore 分析 | anti-views.md（轻量审查）| / |

## 消费契约（强制门禁 — 流程 skill 必读）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读本 `index.md`
2. 按"章节索引"加载必读文件（绝对路径 Read）
3. spec.md 状态追踪段记录"已读 SRE knowledge"清单
4. pre-commit hook 校验记录完整性（lint L12，阶段 5.3 接入）

**何时本目录会被加载**（基础设施与跨期变更触发条件）：
- 任务涉及基础设施编排（`docker` / `kubernetes` / `gitlab-ci`）且含发布/回滚/告警流程设计 → 必读
- 任务涉及 deploy / canary / dry-run / SLO / runbook 或**破坏性跨期数据迁移**（删改列、类型变更、双写回填 EMC）→ 必读
- 常规向后兼容的单步业务表演进（如新增可空列、新建表、并发建索引）→ **不读本目录**（仅读 `../postgres/` 或 `../mysql/`）
- 仅前端 / 仅常规业务编码任务（无 SRE 变更）→ 不读

## LLM 判断是否需要读取

- 任务涉及 5 技术栈任一 + 流程性内容（非纯编码）→ **必读**
- 任务仅涉及单技术栈编码（如 Dockerfile 优化 / `.gitlab-ci.yml` 编写）→ 仅读对应 `../{tech}/red-lines.md`，**不需读** SRE 跨栈
- 业务后端 / 前端 / Flutter 编码任务 → **不读**

## 跨技术栈通用资源（参考）

- `../common/` — dev 跨技术栈通用知识（架构原则 / 设计准则）
- `../docker/`、`../kubernetes/`、`../gitlab-ci/`、`../postgres/`、`../mysql/` — 容器、编排、流水线与数据库编码红线

