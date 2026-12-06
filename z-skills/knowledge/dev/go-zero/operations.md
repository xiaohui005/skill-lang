# Go-Zero 操作步骤与命令模板


## goctl 命令速查

> 红线 #8：所有命令必须显式 `--home $GOCTL_HOME`（详见 `red-lines.md`）。

```bash
GOCTL_HOME="./templates/goctl_template"

# ① Model — 推荐：up.sql 执行后基于数据库连接生成
# DSN 查工作区 AGENTS.md 或开发环境配置（.env / config/dev.yaml 等）
goctl model mysql datasource -url "{DSN}" \
  -table "{table_name}" -dir model/ -c -style go_zero --home $GOCTL_HOME

# ① Model — 备用：无数据库连接时基于 up.sql 生成
goctl model mysql ddl -src "app/migrations/**/up.sql" \
  -dir model/ -c -style go_zero --home $GOCTL_HOME

# ② RPC
cd app/rpc && goctl rpc protoc {service}.proto \
  --go_out=. --go-grpc_out=. --zrpc_out=. -m -style go_zero --home ../../$GOCTL_HOME

# ③ API — 先定位根 API 文件
# 根 API 文件 = 包含 `import` 且聚合所有子模块的入口文件
# 查找：在 app/api/desc/ 下找包含 `import "` 语句的 .api 文件
# 一个项目可能有多个 API 入口（admin 后台 + app 用户端），每个入口独立生成
goctl api validate -api app/api/desc/{entry}.api
goctl api go -api app/api/desc/{entry}.api -dir app/api/ -style go_zero --home $GOCTL_HOME

# ④ OpenAPI 导出（每次 .api 变更后）
# 导出到 docs/backend-api/ 目录，文件名对应 API 入口名
# 单入口：docs/backend-api/admin-api.json
# 多入口：docs/backend-api/admin-api.json + docs/backend-api/app-api.json
goctl api plugin -plugin goctl-swagger="swagger -filename {entry}-api.json" \
  -api app/api/desc/{entry}.api -dir docs/backend-api/
```

### skill 自带模板的 `__MODULE__` 占位替换

goctl 生成 handler.go 后（仅当用 (a) skill 自带模板）：

```bash
mod=$(awk '/^module /{print $2}' go.mod)
grep -rl "__MODULE__" <生成目录> | xargs sed -i.bak "s|__MODULE__|${mod}|g"
find <生成目录> -name '*.bak' -delete
```

## 写代码前的 Read 硬规则

写 Logic / handler / types 转换前，**必须先 Read 对应的 `types/*.go` 或 `*.proto` 文件**，不得假设字段存在。

- API Logic 组装 resp 时，所有引用的 RPC resp 字段**必须在 proto 里能找到**；找不到 → 停下来问用户是否需要新增 proto 字段
- 反例：假设 `result.HasAudio/HasVideo` 是布尔字段，实际 proto 里只有 `audioUrl/videoUrl` 字符串 → 写完才发现要重改


## 新增 RPC 方法前自检（每个新方法都要过）

1. `grep -n "rpc " app/rpc/{service}/{service}.proto` 列出已有方法
2. 判断核心行为：
   - 只读聚合 + 仅为当前 API 使用 → **不新增**，在 API Logic 组合已有 RPC
   - 写操作 / 事务 / 跨 API 复用 / 独立数据所有权 → **新增**
3. 无法组合已有方法实现时再新增

反面案例（GetLiveTimeline）：
- ❌ RPC 新增聚合方法并行查 3 张表 → API 沦为透传（RPC 变胖且不可复用）
- ✅ API 并行调 ListSnapshots + ListChatEvents + ListTranscripts → 在 API Logic 聚合

## 层级职责（违反即触发红线）

| 层级 | 职责 | 不得包含 |
|------|------|---------|
| Handler | 参数绑定 + 调 Logic | 任何业务逻辑 |
| API Logic | types ↔ proto 转换 + 调用 RPC + **只读数据组装**（并行调多个已有 RPC + 格式转换）| 业务验证、数据查询、**写操作**、事务 |
| RPC Logic | 业务验证、查询、操作 | 多表事务（用 Manager） |
| Manager | 跨 Model 事务协调 | 简单单表 CRUD |
| Model | SQL 查询 + 缓存 | 业务规则 |

> Manager 触发条件：单次操作涉及多张表写入，或需要跨 Logic 复用同一事务流程。

## DDL 变更触发链（任意一处变更都必须走完）

```
spec 字段规格变更 → 改 up.sql / down.sql → mysql exec
                 → goctl model 重新生成 → 项目编译验证
```

任意一步遗漏都会导致 model 类型与 DB 实际不一致。**修改 DDL 字段类型 / 新增字段 / 改索引时，最后一步 goctl model 重新生成不可省略**（红线 #10）。


## DDL 写之前先查 DB 版本

```bash
mysql -h <host> -P <port> -u <user> -p<pwd> -e "SELECT VERSION();" 2>&1 | tail -3
# 或 PostgreSQL: psql -c "SELECT version();"
```

版本影响可用语法：
- MySQL 8.0+ 支持 `DROP COLUMN IF EXISTS` / `ADD INDEX IF NOT EXISTS`（写幂等 DDL 必备）/ JSON 函数 / 窗口函数 / CTE
- MySQL 5.7 不支持上述

> **先查版本再写 DDL**，避免写完最低共性语法后才发现可以用更优写法。完整版本兼容矩阵见 `../mysql/basics.md`。

## 编码场景查阅指南（先查再写）

| 编码内容 | 查阅 |
|---------|------|
| DDL / 表结构（MySQL） | `../mysql/` |
| DDL / 表结构（PostgreSQL）| `../postgres/` |
| DDL / 表结构（PostgreSQL）| `../postgres/` |
| API .api 定义 / Handler | `spec-api.md` |
| RPC .proto 定义 / Server | `spec-rpc.md` |
| Model 层 / goctl model | `spec-model.md` |
| Logic 层 / Manager 模式 | `spec-logic.md` |
| asynq Worker | `async-task.md` |
| MCP Tool | `spec-mcp.md` |
| Eino / AI / RAG | `spec-eino.md` |
| 错误处理 errorx | `error-handling.md` |
| Redis 缓存（通用） | `../redis/` |
| Redis 缓存（go-zero 特异 — goctl-gen Model 集成） | `cache.md` |
| 幂等 / 分布式事务 | `consistency.md` |
| 高并发 / 限流 / 熔断 | `resilience.md` |
| 测试规范 | `spec-testing.md` |
| 编码完成自查 | `pitfalls.md` |
| 调试时查阅 | `debug.md` |

## internal/ 公共包速查（编码前先查，避免重复造轮子）

| 包 | 用途 | 关键 API |
|------|------|----------|
| `errorx` | 业务错误码 | `NewBizErrorWithCode()` / `NewSystemError()` |
| `responsex` | HTTP 响应统一包裹 | `HttpResponse()` / `HttpBadResponse()` |
| `rpcx` | RPC client + 拦截器 | `NewZRPCClient()` |
| `jwtx` | Token / Context | `GenerateMemoryToken()` / `GetTenantIdFromCtx()` |
| `validatex` | 参数校验 | `ValidateStruct()` |
| `sqidsx` | ID 编码（对外暴露） | `Encode()` / `Decode()` |
| `asynqx` | Worker 队列 + 幂等 TaskID | `TaskIDWithMinute()` |
| `testx` | 集成测试环境初始化 | `InitTestEnv()` |

## 参数校验规范（两层架构）

```
请求进入 → Handler 层：validatex 结构体校验（格式/必填/范围）
         → Logic/Manager 层：业务规则校验
         → DB 写入前：data_validator 数据清洗（NaN/Inf/截断/控制字符）
```

- **validatex**（`internal/validatex/validate.go`）：基于 `go-playground/validator`，ServiceContext 初始化，Handler 中调 `svcCtx.Validate.ValidateStruct(req)`
- **data_validator**（`internal/utils/data_validator.go`）：`ValidateFloat64`（NaN/Inf 防御）、`SafeDivide`（除零防御）、`TruncateString`（UTF-8 安全截断）、`SanitizeString`（清理控制字符）

`validate` tag + `label` tag 搭配示例：
```go
type CreateKnowledgeReq struct {
    Title   string `json:"title"   validate:"required,min=1,max=200" label:"标题"`
    Content string `json:"content" validate:"required,min=1"         label:"内容"`
    Type    string `json:"type"    validate:"required,oneof=note snippet rule" label:"类型"`
    Score   float64 `json:"score"  validate:"omitempty,gte=0,lte=100" label:"评分"`
}
```

`label` tag 提供中文字段名，validatex 返回的中文消息**直接作为用户提示**。

## 变更传播链（避免"改了一处，漏改三处"）

| 链路 | 步骤 |
|------|------|
| `.proto` 变更 | 重新生成 RPC → RPC Logic 适配 → API Logic 转换适配 → 文档/调用方确认 |
| `.api` 变更 | 重新生成 API → Handler/Logic 入参与响应适配 → `docs/backend-api/openapi.json` 更新 → 前端通知 |
| 错误码变更 | `errorx` → RPC 错误映射 → API 响应封装 → 前端错误处理映射更新 |
| SQL DDL 变更 | SQL → model 生成/适配 → Logic/Manager 兼容处理 → 迁移脚本与回滚脚本 → 校验 SQL |
| 缓存键/策略变更 | key/TTL → 读写路径一致性 → 失效策略验证 → 并发场景验证 |

**快速规则**：
- 只改协议文件不生成代码：禁止
- 只改 SQL 不校验回滚：禁止
- 涉及跨层改动必须在 PR 描述写清"已检查传播链"

## 编码完成自检表（在派 code-reviewer 前必过）

```
□ goctl 命令是否带 --home $GOCTL_HOME（防模板退化）
□ DDL 改了 → goctl model 已重生成？（红线 #10）
□ .api 改了 → OpenAPI 已用 goctl-swagger 重新导出到 docs/backend-api/？
□ .proto 改了 → goctl rpc protoc 已重新生成？
□ tasks.md 所有子任务已勾选 / 阻塞项已记录？
□ 没有手写 handler/logic/types/model 文件？（红线 #1）
□ API Logic 中没有 .Find/.Create/.Update 写操作？（红线 #3）
□ .api 字段未用指针类型？（红线 #5）
□ Resp 含 Success/Data/Total 且显式赋值 true？（红线 #12）
□ deltas.md 全部 pending 已转 patch（applied 状态）？
□ 累计 patches < 3（否则告警提议出 v2 spec）？
□ 生成的代码 go build 通过？
□ go test ./... 通过、go vet ./... 通过？
```


## 项目根文件预读（每次进 spec 前 30 秒）

- `AGENTS.md` 或 `CLAUDE.md`（项目级约定，含开发规范、特殊机制、deploy 重启要求等）
- `.env` / `config/*.yaml`（数据库连接、外部服务配置 → 区分"本项目代码内服务" vs "外部依赖"）
- 入口文件（`main.go` / `app/api/desc/*.api`）
- 顶层目录布局（识别微服务边界 / 单体模块）

> 避免误把外部服务当内部、误判项目类型。来源：。
