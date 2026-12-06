# Worker 异步任务服务规范

> 基于 Asynq 的异步任务服务开发规范。仅保留本项目落地需要的信息。

## 适用场景

适合"可异步、可重试、可补偿"的任务：

- 外部系统同步
- 批量处理
- 通知/回调
- 非强一致的后处理流程

不适合：必须同步返回结果的核心写路径。

## 项目结构约定

```
app/worker/
├── worker.go                      # 入口
├── etc/worker.yaml                # 配置
├── internal/
│   ├── config/                    # 配置结构体
│   ├── svc/                       # ServiceContext
│   ├── logic/                     # 任务处理逻辑
│   └── register/                  # Handler 集中注册
```

- 入口：`app/worker/worker.go`
- 任务处理：`app/worker/internal/logic/`
- 依赖注入：`app/worker/internal/svc/`
- 配置：`app/worker/etc/worker.yaml`

## 任务定义约定

- 任务类型统一前缀：`domain:action`，如 `memory:sync`
- payload 使用 JSON，可版本化（保留 `version` 字段）
- 幂等键明确（如业务主键/外部请求 ID）

```go
type SyncPayload struct {
    Version  int64  `json:"version"`
    TenantID int64  `json:"tenant_id"`
    MemoryID int64  `json:"memory_id"`
    ReqID    string `json:"req_id"`
}
```

## Handler 开发

### 主程序约定

主程序遵循标准 asynq 初始化模式，项目特有约定：

- **队列优先级**：`critical:6 / default:3 / low:1`
- **并发数**：从配置文件 `c.Worker.Concurrency` 读取，禁止硬编码
- **ErrorHandler**：统一使用 `logx.WithContext(ctx).Errorf("task failed: type=%s err=%v", t.Type(), err)` 格式记录日志
- **Handler 注册**：集中在 `register/register.go`，新增任务类型只改此文件

```go
// register/register.go — 集中注册，保持 worker.go 简洁
func RegisterHandlers(mux *asynq.ServeMux, svcCtx *svc.ServiceContext) {
    mux.HandleFunc("memory:sync", logic.NewSyncLogic(svcCtx).ProcessTask)
    // 新增任务在此追加
}
```

### ServiceContext

ServiceContext 注入 DB、Redis、RPC 客户端，遵循 go-zero 标准 svc 模式。

### Logic 模式

```go
// app/worker/internal/logic/xxxlogic.go
type XxxLogic struct {
    svcCtx *svc.ServiceContext
}

func NewXxxLogic(svcCtx *svc.ServiceContext) *XxxLogic {
    return &XxxLogic{svcCtx: svcCtx}
}

func (l *XxxLogic) ProcessTask(ctx context.Context, t *asynq.Task) error {
    var p payload.XxxPayload
    if err := json.Unmarshal(t.Payload(), &p); err != nil {
        return asynq.SkipRetry // 参数错误，跳过重试
    }
    return l.handle(ctx, p)
}
```

### Handler 规范

- 先做参数校验，失败直接返回 `asynq.SkipRetry`
- 业务错误分层：可重试（返回 `error`） vs 不可重试（返回 `asynq.SkipRetry`）
- 必须打结构化日志（任务 ID、业务 ID、重试次数）

```go
func (h *SyncHandler) ProcessTask(ctx context.Context, t *asynq.Task) error {
    var p SyncPayload
    if err := json.Unmarshal(t.Payload(), &p); err != nil {
        return asynq.SkipRetry
    }

    if err := h.logic.Sync(ctx, p); err != nil {
        if isPermanent(err) {
            return asynq.SkipRetry
        }
        return err // 可重试错误
    }
    return nil
}
```

## 入队规范

- 明确重试次数、超时、队列优先级
- 非幂等任务禁止无限重试
- 涉及状态流转的任务必须记录来源与触发原因

```go
task := asynq.NewTask("memory:sync", payloadBytes)
info, err := client.EnqueueContext(ctx, task,
    asynq.Queue("default"),
    asynq.MaxRetry(10),
    asynq.Timeout(30*time.Second),
)
```

## 错误处理与重试

- 重试只针对"暂时性失败"（网络抖动、下游超时）
- 参数错误、数据状态非法等直接 `SkipRetry`
- 配置死信/失败告警，避免静默堆积

> 数据一致性与幂等设计见 `@resources/data-consistency.md`

## 监控与发布

### 运行状态观测

开发/测试环境使用 asynqmon 观察队列状态：

```bash
asynqmon --redis-addr=localhost:6379
```

生产环境通过 asynqmon 的 Prometheus exporter 接入统一监控。

### 发布检查清单

- [ ] 新任务类型已注册并有处理函数
- [ ] payload 向后兼容策略明确
- [ ] 幂等键与重试策略明确
- [ ] 失败告警/回放方案可执行
- [ ] 已验证任务在下游异常时的退避与恢复行为
