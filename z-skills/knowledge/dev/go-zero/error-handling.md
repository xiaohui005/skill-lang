# 错误处理与响应规范

> 本文档以当前仓库实现为准：`internal/errorx` + `internal/responsex` + `internal/rpcx`。

## 目标

- 统一错误码语义（请求/业务/系统）
- 统一 HTTP 响应包裹格式（`success/data/msg/showType`）
- 统一 RPC 与 API 之间的错误传递方式

## 错误码分层（errorx）

### 区间约定

| 区间 | 类型 | 展示建议 |
|---|---|---|
| 100000-199999 | 请求/鉴权错误 | Error（红色） |
| 200000-299999 | 业务错误 | Warning（黄色） |
| 300000-399999 | 系统错误 | Error（红色） |

### 当前代码中的核心错误码（节选）

```go
const (
    // 请求/鉴权
    RequestParamError     = 100000
    UserAuthFailError     = 100001
    UserTokenInvalidError = 100002
    IllegalOperationError = 100003

    // 业务
    BizCommonError        = 200000
    DataNotFoundError     = 200001
    DataAlreadyExistsError= 200002
    DataDisabledError     = 200003
    DataHasRefError       = 200004

    // 系统
    SystemCommonError     = 300000
    GrpcInvokeError       = 300001
    DBError               = 300002
)
```

> 完整定义以 `internal/errorx/errorx.go` 为准。

## 推荐构造方式

```go
// 参数错误
return nil, errorx.NewRequestParamError("参数不合法")

// 业务错误（推荐带明确 code）
return nil, errorx.NewBizErrorWithCode(errorx.DataNotFoundError, "数据不存在")

// 系统错误
return nil, errorx.NewSystemError("系统异常")
```

## HTTP 响应包裹（responsex）

### 成功响应

`responsex.HttpResponse` 在 `err == nil` 时统一返回：

```json
{"success": true, "data": {...}}
```

### 错误响应

`responsex.HttpResponse` 在 `err != nil` 时统一返回 HTTP 200，并根据错误码区间生成：

- 业务错误（200000-299999）

```json
{"success": false, "msg": "业务提示", "showType": 1}
```

- 其他错误

```json
{"success": false, "msg": "错误信息", "showType": 2}
```

其中：

- `showType=1`：Warning
- `showType=2`：Error
- `showType=3`：Success（`MsgSuccess` 场景）

### 特殊场景

- `responsex.HttpBadResponse`：
  - `UserAuthFailError` -> HTTP 401
  - 其他 -> HTTP 400 + `{"success": false, "msg": "...", "showType": 2}`
- `responsex.ParamErrorResponse`：HTTP 200 + Error 响应

## RPC 错误透传链路

当前项目通过拦截器处理 API <-> RPC 的错误语义一致性：

- 服务端：`ConvertErrorToGrpcStatusInterceptor`
- 客户端：`ConvertGrpcStatusToErrorInterceptor`

### 透传流程

```mermaid
flowchart LR
    A[RPC Logic<br/>返回 CodeError] --> B[Server 拦截器<br/>CodeError → gRPC Status]
    B --> C[gRPC 传输层<br/>Status Code + Message]
    C --> D[Client 拦截器<br/>gRPC Status → CodeError]
    D --> E[API Logic<br/>透传 err]
    E --> F[responsex<br/>CodeError → HTTP JSON]
```

### 拦截器注册

**Server 端 — RPC 服务启动时注册**

```go
// app/rpc/hive.go
func main() {
    // ...
    s := zrpc.MustNewServer(c.RpcServerConf, func(grpcServer *grpc.Server) {
        // 注册 RPC 服务
    })
    // 注册 Server 拦截器：CodeError → gRPC Status
    s.AddUnaryInterceptors(rpcx.ConvertErrorToGrpcStatusInterceptor())
    defer s.Stop()
    s.Start()
}
```

**Client 端 — RPC 客户端创建时注册**

```go
// app/api/internal/svc/service_context.go
func NewServiceContext(c config.Config) *ServiceContext {
    return &ServiceContext{
        Config: c,
        HiveRpc: rpcx.NewZRPCClient(
            c.HiveRpc,
            // 注册 Client 拦截器：gRPC Status → CodeError
            zrpc.WithUnaryClientInterceptor(rpcx.ConvertGrpcStatusToErrorInterceptor),
        ),
    }
}
```

实践要求：

1. RPC Logic 直接返回 `errorx.CodeError`（可 `errors.Wrap` 增强上下文）
2. API Logic 不吞错，直接透传 `err`
3. 由统一响应层完成最终展示格式转换

## 代码检查清单

- [ ] 是否使用 `errorx` 构造业务错误，而不是魔法数字/字符串
- [ ] 业务错误是否使用 `NewBizErrorWithCode` 指定具体 code
- [ ] API Logic 是否只做转换、不做错误语义重写
- [ ] Handler 是否统一走 `responsex.HttpResponse`
- [ ] 错误日志是否包含必要上下文（入参、关键 ID、下游信息）
