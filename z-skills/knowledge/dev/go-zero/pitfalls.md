# 常见问题与排查（合并版）

> 结构：按”症状 -> 常见陷阱 -> 排查步骤 -> 修复建议”。

## 1) 启动失败

### 症状 A：`config validation failed`

常见陷阱：

- Config 新增字段但 YAML 未配置
- 必填字段未加 `optional/default`

排查步骤：

1. 对照 `etc/*.yaml` 与 Config 结构体字段
2. 检查新增字段标签（`optional/default/options`）

修复建议：

```go
type Config struct {
    rest.RestConf
    NewService string `json:",optional"`
    MaxRetry   int    `json:",default=3"`
}
```

### 症状 B：端口占用 / 依赖连接失败

常见陷阱：

- 服务端口冲突
- MySQL DSN 缺 `parseTime=true`
- Redis 类型配置错误（`node/cluster`）

排查步骤：

```bash
lsof -i :8080
```

- 检查 MySQL/Redis 配置是否与环境一致
- 检查容器网络地址（本机/容器内地址差异）

## 2) 代码生成异常

### 症状 A：新增接口后路由不生效

常见陷阱：

- 手动创建 handler/logic，未由 goctl-gen 管理
- 修改 `.api` 后未重新生成

修复建议（项目约定）：

```bash
goctl-gen api go -api app/api/desc/hive.api -dir app/api/ -style go_zero
```

### 症状 B：Model 生成后自定义代码丢失

常见陷阱：

- 在 `*_gen.go` 中写业务代码

修复建议：

- 自定义逻辑仅写 `*model.go`
- `*_gen.go` 仅由 goctl-gen 生成

## 3) 请求 404 / 参数解析失败

### 症状 A：路由 404

常见陷阱：

- `@server(prefix)` 与实际请求路径不一致
- HTTP 方法不一致
- 修改 `.api` 后忘记生成

排查步骤：

1. 对照 `.api` 中 prefix + path
2. 确认方法（GET/POST）
3. 重新生成并重启服务

### 症状 B：参数拿不到

常见陷阱：

- 标签用错：`path/form/json/header` 混用

修复建议：

```go
type GetUserReq struct {
    Id    int64  `path:"id"`
    Token string `header:"Authorization"`
}

type ListReq struct {
    Page int64 `form:"page"`
}
```

## 4) 数据异常 / 事务不一致

### 症状 A：事务执行失败但数据被提交

常见陷阱：

- `TransactCtx` 内记录了错误但 `return nil`

修复建议：

```go
err := m.TransactCtx(ctx, func(ctx context.Context, session sqlx.Session) error {
    if _, err := session.ExecCtx(ctx, "INSERT ..."); err != nil {
        return err // 必须返回 error 才会回滚
    }
    return nil
})
```

### 症状 B：数据不存在判断失效

常见陷阱：

- 用 `sql.ErrNoRows` 判断 go-zero 查询错误

修复建议：

```go
if err == model.ErrNotFound {
    return nil, errorx.NewBizErrorWithCode(errorx.DataNotFoundError, "数据不存在")
}
```

## 5) 缓存不一致

### 症状：更新后读到旧值 / 命中异常

常见陷阱：

- 先删缓存后更新 DB
- 手写缓存 key 与 goctl-gen 自动 key 冲突

修复建议：

- 使用 Cache-Aside：先更新 DB，再删缓存
- 业务自定义 key 用独立前缀（如 `biz:*`）
- 缓存一致性深度策略参考：`./consistency.md`

## 6) 异步任务中断

### 症状：goroutine 内 RPC/IO 偶发失败

常见陷阱：

- 异步流程使用请求上下文 `l.ctx`（请求结束后被取消）

修复建议：

```go
go func() {
    asyncCtx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
    defer cancel()
    _ = l.svcCtx.NotifyRpc.Send(asyncCtx, req)
}()
```

高可靠场景优先用 Asynq。

## 7) RPC 调用异常

### 症状 A：`no available server`

常见陷阱：

- Etcd Key 不一致
- 客户端/服务端不在同一 Etcd

排查步骤：

1. 确认服务已注册
2. 对比客户端配置 Key 与服务注册 Key
3. 检查网络连通性

### 症状 B：`context deadline exceeded`

常见陷阱：

- 超时链配置错误（API <= RPC）

修复建议：

- 保持 `API timeout > RPC timeout > DB timeout`

## 8) 性能异常

### 症状 A：慢查询 / 接口变慢

排查步骤：

1. 查看慢日志与 `slowcall`
2. `EXPLAIN` 检查索引命中
3. 检查是否 N+1 查询
4. 大分页改游标分页

### 症状 B：内存持续上升

常见原因：

- goroutine 泄漏
- 连接未关闭
- 本地缓存无上限

排查建议：

- 用 pprof 看 goroutine/heap
- 排查长期阻塞与未释放资源

## 9) Go 语法红线（跨语言混用）


在 `internal/` / `pkg/` 等非 goctl 生成的业务包下写 Go 代码时，**必须遵循 Go 语法规范**，不得混入其他语言：

- ✅ 正确：
  ```go
  import (
      "context"
      "fmt"
      "github.com/gorilla/websocket"
  )
  ```
- ❌ 错误（Python 风格）：`from context import fmt` / `from gorilla.websocket import Conn`
- ❌ 错误（JS/TS 风格）：`import fmt from "fmt"` / `import { Conn } from "websocket"`

**观察到的真实案例**：生成 WebSocket 客户端 `ws.go` 时 assistant 误用 `from X import Y`，提交后立即自纠"写错了，Go 不能 from import"。本可一次写对，避免返工。

## 10) 最小回归清单（修复问题后）

- [ ] 复现用例已新增（或回归步骤已固化）
- [ ] `go test ./...` 通过
- [ ] `go vet ./...` 通过
- [ ] 关键链路手工验证（至少 1 条）
- [ ] 风险与回滚路径已记录（medium+）
