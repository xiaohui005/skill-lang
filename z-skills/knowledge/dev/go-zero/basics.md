# Go-Zero 基础信息

go-zero 微服务后端项目的目录约定、工具链、产出规范、internal/ 公共包速查。

## 项目目录约定

```
{project-root}/
├── app/
│   ├── api/                       # API 网关层
│   │   ├── desc/                  # .api 定义（按模块拆分 + 主入口 import）
│   │   ├── internal/              # goctl 生成（不可手改）
│   │   │   ├── handler/           # 自动生成
│   │   │   ├── logic/             # 自动生成（业务代码写在这里）
│   │   │   └── types/             # 自动生成
│   │   └── etc/                   # 配置文件
│   ├── rpc/                       # RPC 服务层（多服务）
│   │   ├── core/                  # 核心业务 RPC
│   │   ├── wechat/                # 其他业务 RPC
│   │   └── ...
│   ├── worker/                    # asynq Worker
│   └── mcp/                       # MCP Server（AI 工具桥接）
├── model/                         # goctl model 生成（多 module 共享）
├── internal/                      # 公共包（errorx / responsex / rpcx 等）
├── pkg/                           # 业务无关公共包（如 ai 组件初始化）
├── docs/
│   ├── dev-architect/spec/        # 架构 spec
│   ├── dev-architect/ARCHITECTURE.md
│   ├── dev-backend/{date}-{topic}/ # 编码任务目录（tasks.md / up.sql / down.sql / deltas.md）
│   └── backend-api/               # OpenAPI 导出
├── go.mod
├── AGENTS.md / CLAUDE.md          # 项目级约定
└── etc/, scripts/, deploy/        # 各类辅助
```

## 产出规范

| 产出物 | 路径 | 说明 |
|--------|------|------|
| up.sql | `app/migrations/{date}-{topic}-up.sql` | 数据库正向变更脚本 |
| down.sql | `app/migrations/{date}-{topic}-down.sql` | 数据库回滚脚本 |
| 编码产出 | 项目源码各目录 | goctl 生成框架，Logic / Manager / Model 自定义方法手写 |
| OpenAPI | `docs/backend-api/{entry}-api.json` | 多入口分别导出 |

## 工具链

| 工具 | 版本 / 来源 | 用途 |
|---|---|---|
| Go | ≥ 1.21 | 主语言 |
| goctl | go-zero 官方 | 代码生成（API / RPC / Model） |
| asynq | github.com/hibiken/asynq | 异步任务队列 |
| Eino | github.com/cloudwego/eino | AI 应用框架（RPC / Worker 内使用） |
| MCP SSE | 自研 | AI 助手桥接层 |
| validator | github.com/go-playground/validator | 参数校验（封装到 internal/validatex） |
| squirrel | github.com/Masterminds/squirrel | SQL 构造器（List 类查询） |
| sqlx | github.com/zeromicro/go-zero/core/stores/sqlx | 事务 / 数据库会话 |

## internal/ 公共包速查（与 operations.md 一致）

| 包 | 用途 | 关键 API |
|---|---|---|
| `errorx` | 业务错误码 | `NewBizErrorWithCode()` / `NewSystemError()` |
| `responsex` | HTTP 响应统一包裹 | `HttpResponse()` / `HttpBadResponse()` / `ParamErrorResponse()` |
| `rpcx` | RPC client + 拦截器 | `NewZRPCClient()` |
| `jwtx` | Token / Context | `GenerateMemoryToken()` / `GetTenantIdFromCtx()` |
| `validatex` | 参数校验 | `ValidateStruct()`（基于 go-playground/validator） |
| `sqidsx` | ID 编码（对外暴露） | `Encode()` / `Decode()` |
| `asynqx` | Worker 队列 + 幂等 TaskID | `TaskIDWithMinute()` |
| `testx` | 集成测试环境初始化 | `InitTestEnv()` |
| `enumx` | 枚举类型抽象（项目按需建）| 见 spec-logic.md § 枚举规范 |

> 详细 reasoning + 反例见 `operations.md` § internal/ 公共包速查。

## 错误码区间约定（errorx）

| 区间 | 类型 | 展示建议 |
|---|---|---|
| 100000-199999 | 请求/鉴权错误 | Error（红色） |
| 200000-299999 | 业务错误 | Warning（黄色） |
| 300000-399999 | 系统错误 | Error（红色） |

详见 `error-handling.md`。

## 响应结构契约（DataResponseBean）

后端使用 `responsex.HttpResponse` 统一包裹响应：

```json
// 成功
{"success": true, "data": {"id": 123, "name": "张三"}}

// 列表
{"success": true, "data": [...], "total": 100}

// 业务错误
{"success": false, "msg": "手机号已存在", "showType": 1}

// 系统错误
{"success": false, "msg": "服务器内部错误", "showType": 2}
```

| showType | 含义 | 前端行为 |
|---|---|---|
| 0 | silent | 静默处理，不展示 |
| 1 | message.warn | 警告提示（轻量） |
| 2 | message.error | 错误提示（醒目） |
| 4 | notification | 通知栏提示（右上角） |
| 9 | page | 跳转错误页 |

> 详见 `red-lines.md` 红线 #12 + `spec-api.md` § 响应结构规范。

## 学习资源

- go-zero 官方文档：https://go-zero.dev
- goctl 命令参考：https://go-zero.dev/docs/tasks/installation/goctl
- asynq：https://github.com/hibiken/asynq
- Eino：https://github.com/cloudwego/eino
