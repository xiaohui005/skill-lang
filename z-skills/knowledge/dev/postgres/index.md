# PostgreSQL 知识库

## 介绍

本知识库面向所有使用 PostgreSQL（14–18+，含 TimescaleDB 扩展可选场景）作为关系型数据库的项目（不限 Java / Spring Boot / Go / Node.js 等技术栈），覆盖红线约束、类型与索引建模、版本化增量迁移流程、并发索引超时控制及 SQL/DDL 审查清单。

- 适用：所有使用 PostgreSQL（含 TimescaleDB 超表扩展）作为关系型数据库的项目
- 不适用：MySQL / TiDB（→ `../mysql/`）、MongoDB / SQLite 等其他数据库
- 仓库规范优先级：若目标仓库有专属数据库迁移门禁文档（如 `CLAUDE.md` / `AGENTS.md` 引用的迁移规范），按 `habits.md` 规则优先级优先遵守项目规范

## 文件清单

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `red-lines.md` | 14 条 PostgreSQL 与版本化迁移红线（🔴 10 / 🟡 3 / 🟢 1） | `z-spec` 决策 + `z-execute` 写 DDL/SQL + 收口审查必读 |
| `basics.md` | PG 14–18+ 与 TimescaleDB 类型映射、索引选型、`ON CONFLICT` 幂等、锁级别速查 | `z-spec` 决策 + `z-execute` 编码 + `z-debug` / `z-explore` 按需 |
| `operations.md` | 版本化增量迁移模板、`CONCURRENTLY` 非事务并发索引、验证与 `EXPLAIN` 检查清单 | `z-execute` 写 DDL/迁移必读 |
| `review.md` | DDL 与 SQL 审查清单 + 危险信号表 + 反方视角四问 | 收口审查 / 变更自检必读 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| **z-spec 决策** | `red-lines.md` + `basics.md` | `operations.md` |
| **z-execute 写 DDL 迁移** | `red-lines.md` + `operations.md` | `basics.md` + `../sre/db-migration.md` |
| **z-execute 写查询 / 数据访问** | `red-lines.md` + `basics.md` | `review.md` |
| **z-debug 排障** | `basics.md` + `operations.md` | `red-lines.md` |
| **z-explore 调研** | `basics.md`（类型与索引） | `red-lines.md` |
| **收口审查（Review）** | `review.md` + `red-lines.md` | `operations.md` |

## 消费契约（强制门禁 — 流程 skill 必读）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读 `./index.md`（本文件）
2. 按"章节索引"加载对应必读文件
3. `spec.md` 状态追踪段记录"已读 knowledge"清单（含相对路径或文档标识 + 时间戳）
4. 若目标仓库 `CLAUDE.md` / `AGENTS.md` 声明了专属数据库规则或迁移门禁文档，按优先级优先读取并核对

子代理派遣时：
- 父 skill 只传 task facts、产物路径与 `knowledge_scope_hint`；子代理自读本 `index.md`、`red-lines.md` 与对应 `operations.md` / `review.md` / `basics.md`

## LLM 判断是否需要读取

- 项目 `CLAUDE.md` / `AGENTS.md` 技术栈声明 `postgresql` / `postgres` / `timescaledb` → **必读**
- 任务涉及 `*.sql` 迁移脚本、新建/修改表结构、索引、Trigger/Function、ORM/SQL 查询编写或性能排查 → **必读**
- 涉及大表分期变更、字段重命名/改类型/删列或迁移发布回滚流程 → **同时读** `../sre/db-migration.md`
- 任务仅涉及 MySQL / TiDB / MongoDB → **不读**（使用对应数据库知识库）

## 跨技术栈通用资源（参考）

- `../common/` — 跨 dev 技术栈通用知识
- `../sre/db-migration.md` — 跨库通用的 EMC 分期迁移、单向/双向迁移策略与 SRE 风险分级
- 目标仓库 `CLAUDE.md` / `AGENTS.md` 引用的专属数据库与迁移门禁文档（若有）
