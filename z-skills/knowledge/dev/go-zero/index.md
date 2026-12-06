# Go-Zero 知识库

## 介绍

本知识库面向 Go-Zero 微服务后端开发，覆盖 API/RPC/Worker 编码规范、事务边界决策、异步任务、goctl 工具链、validatex 参数校验、Eino AI / MCP 集成。

- 适用：使用 go-zero 框架的微服务后端项目
- 不适用：纯 net/http / gin / echo 的 Go 项目（仅参考 `../common/`）；前端开发；Dockerfile / K8s / CI/CD（→ `../sre/`）

**数据库 / 缓存通用规范已拆出独立知识库**（v3.x audit P1.A）：
- DDL（MySQL / PostgreSQL）→ `../mysql/` / `../postgres/`
- Redis 通用（Key 命名 / TTL / 锁 / 击穿穿透雪崩）→ `../redis/`
- 本知识库 `cache.md` 仅保留 go-zero 特异（goctl-gen Model 集成 + 项目级前缀约定）

## 文件清单

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `red-lines.md` | 25 条编码红线（🔴 20 / 🟡 4 / 🟢 1）+ goctl --home 三段式 + DataResponseBean 契约 | spec / execute / review 必读 |
| `operations.md` | goctl 命令速查 + 写代码 Read 硬规则 + 新增 RPC 自检 + 层级职责 + DDL 触发链 + 编码自检表 | execute 编码 必读 |
| `debug.md` | Go-Zero 系统性调试四阶段 + 常见陷阱 + 3 次失败上报 | debug 必读 |
| `basics.md` | 项目目录约定 + 工具链 + internal/ 公共包 + 错误码区间 + DataResponseBean 契约 | 全阶段 按需 |
| `spec-api.md` | API 规范 — 路由 / @server / 类型 / Tag / 中间件 / 响应 / 版本化 / 指针字段反例 | execute 写 .api 时 必读 |
| `spec-rpc.md` | RPC 规范 — proto 组织 / 多服务 / Server 实现 | execute 写 .proto 时 必读 |
| `spec-logic.md` | Logic 层 — 分层职责 / CRUD 模板 / Manager / 枚举 / 批量 / 分页 / 幂等 / 数据范围 | execute 写 logic 必读 |
| `spec-model.md` | Model 层 — 自定义方法 / sql.Null / 富方法 / 缓存集成 | execute 写 model 必读 |
| `spec-mcp.md` | MCP Tool / Resources / Prompts 规范 | 写 MCP 时 必读 |
| `spec-eino.md` | Eino AI 应用集成（ChatModel / Embedding / Tool）| 写 AI 功能时 必读 |
| `spec-testing.md` | 测试规范 — 必写 / 可跳过 / 集成测试 testx | review / 写测试时 必读 |
| `async-task.md` | 特殊主题 — asynq Worker 异步任务（Payload / 幂等 / 重试 / 队列） | 涉及 Worker 时 必读 |
| `cache.md` | 特殊主题 — go-zero 特异（goctl-gen Model 缓存集成 + 项目前缀约定 + 交叉引用 redis/consistency/resilience）| 涉及 Model 缓存集成时 必读 |
| `consistency.md` | 特殊主题 — 数据一致性（事务 / Cache-Aside / 幂等 / 状态机） | 涉及多服务/缓存一致性 必读 |
| `error-handling.md` | 特殊主题 — errorx / responsex / RPC↔API 错误传递 / showType | 涉及错误处理 必读 |
| `resilience.md` | 特殊主题 — mr / SingleFlight / breaker / TokenLimiter / Shedder | 涉及高并发/限流时 必读 |
| `pitfalls.md` | 特殊主题 — 启动失败 / 编译错 / RPC / 缓存 / Worker 常见症状排查 | debug 时 按需 |
| `templates/goctl_template/` | 项目自带 goctl 模板（56 个 .tpl 文件，覆盖 api / rpc / model / mongo / kube / docker / gateway） | goctl 命令 --home 指向时 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| **z-spec 决策** | `red-lines.md` + `basics.md` | `spec-api.md` / `spec-rpc.md` / `spec-logic.md` / `consistency.md` / 特殊主题 |
| **z-execute 写 .api** | `red-lines.md` + `operations.md` + `spec-api.md` | `error-handling.md` |
| **z-execute 写 .proto** | `red-lines.md` + `operations.md` + `spec-rpc.md` | `error-handling.md` |
| **z-execute 写 Logic** | `red-lines.md` + `operations.md` + `spec-logic.md` | `consistency.md` / `error-handling.md` |
| **z-execute 写 Worker** | `red-lines.md` + `operations.md` + `async-task.md` | `consistency.md` / `error-handling.md` |
| **z-execute 涉及 DDL** | `red-lines.md` + `operations.md` + 独立数据库知识库 `../mysql/` 或 `../postgres/` | `spec-model.md` |
| **z-execute 涉及缓存** | `red-lines.md` + `../redis/`（通用）+ `cache.md`（go-zero 特异）+ `consistency.md` | `resilience.md` |
| **z-execute 涉及 AI/MCP** | `red-lines.md` + `spec-eino.md` 或 `spec-mcp.md` | `resilience.md` |
| **z-debug bug** | `debug.md` + `red-lines.md` | `pitfalls.md` / `operations.md` / `error-handling.md` |
| **z-explore 分析** | `review.md`（轻量审查模式）+ `basics.md` | / |

## 消费契约（强制门禁 — 流程 skill 必读）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读 `./index.md`（本文件）
2. 按"章节索引"加载必读文件（绝对路径 Read）
3. spec.md 状态追踪段记录"已读 knowledge"清单（含路径 + 时间戳）
4. pre-commit hook 校验记录完整性（lint L12，阶段 5.3 接入）

子代理派遣时：
- 父 skill 只传 task facts、产物路径与 `knowledge_scope_hint`

## LLM 判断是否需要读取

- 项目 CLAUDE.md `## 技术栈` 段声明 `go-zero` / `goctl` → **必读**
- 任务涉及 `app/api/desc/*.api` / `app/rpc/*/*.proto` / `app/worker/` / `goctl ` 命令 → **必读**
- 任务涉及 `internal/errorx` / `internal/responsex` / `internal/rpcx` / `model/` 自定义方法 → **必读**
- 任务仅涉及 net/http / gin / echo（非 go-zero）→ **不读**（仅参考 `../common/`）

## 跨技术栈通用资源（参考）

- `../../../conventions/habits.md` — 验证与测试策略约定

**独立技术栈知识库**（数据库 / 缓存通用）：

- `../mysql/` — MySQL / TiDB DDL 通用规范
- `../postgres/` — PostgreSQL DDL 通用规范
- `../redis/` — Redis Key 命名 / TTL / 锁 / 击穿穿透雪崩通用规范

## 推迟项（manager 跟踪）

无。dev-backend 仅 1 个 go-zero 框架，所有内容已迁本知识库。
