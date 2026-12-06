# 弹性与并发模式

## 选型速查

| 场景               | 工具                      | 说明                    |
| ------------------ | ------------------------- | ----------------------- |
| 扇出并发查询       | `mr.Finish`               | 并发执行，收敛 error    |
| 结果集聚合         | `mr.MapReduce`            | 显式 mapper/reducer     |
| 热点 key 防击穿    | `syncx.SingleFlight`      | 同 key 请求合并         |
| 下游高错误率保护   | `breaker.NewBreaker`      | 熔断，快速失败          |
| 防突发流量         | `limit.NewTokenLimiter`   | 分布式令牌桶            |
| 时间窗口限额       | `limit.NewPeriodLimit`    | 按周期配额              |
| 系统过载保护       | `load.NewAdaptiveShedder` | CPU 自适应卸载          |
| 外部调用失败重试   | `retry.Do`                | 指数退避                |
| 批量任务并发控制   | `threading.NewTaskRunner` | Worker Pool             |
| 外部 HTTP API 调用 | `http.Client` + `breaker` | 固定 Timeout + 熔断保护 |

---

## 并发模式

### mr.Finish（扇出并发）

```go
err := mr.Finish(func() error {
    user, err = l.svcCtx.UserRpc.GetUser(ctx, req)
    return err
}, func() error {
    orders, err = l.svcCtx.OrderRpc.ListOrder(ctx, req)
    return err
})
```

适用：聚合详情页、多下游独立查询。任一失败则整体失败。

### mr.MapReduce（并发 + 聚合）

```go
results, err := mr.MapReduce(
    func(source chan<- any) {
        for _, id := range userIds { source <- id }
    },
    func(item any, writer mr.Writer, cancel func(error)) {
        id := item.(int64)
        data, err := l.fetchUser(id)
        if err != nil { cancel(err); return }
        writer.Write(data)
    },
    func(pipe <-chan any, writer mr.Writer, cancel func(error)) {
        var list []*User
        for item := range pipe { list = append(list, item.(*User)) }
        writer.Write(list)
    },
    mr.WithWorkers(10),
)
```

### SingleFlight（防缓存击穿）

```go
val, err, _ := l.svcCtx.Sf.Do("user:123", func() (any, error) {
    return l.svcCtx.UserModel.FindOne(ctx, 123)
})
user := val.(*model.User)
```

key 必须稳定可控；仅合并"同 key 同时刻"请求，不替代缓存。

### 异步 goroutine 上下文隔离

```go
// ✅ 独立 context，不复用请求 ctx
go func() {
    asyncCtx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
    defer cancel()
    _ = l.svcCtx.NotifyRpc.Send(asyncCtx, req)
}()
```

---

## 熔断器

go-zero 对所有 RPC/DB/Redis 调用**自动启用**熔断（Google SRE 算法）。手动熔断用于外部 HTTP 等自定义调用：

```go
brk := breaker.NewBreaker(breaker.WithName("external-api"))

err := brk.DoWithAcceptableCtx(ctx, func() error {
    return callExternalAPI()
}, func(err error) bool {
    // true = 接受此错误（不计入失败率）
    return errors.Is(err, ErrTemporary)
})

if err != nil {
    // 熔断打开时返回 breaker.ErrServiceUnavailable
    return nil, errorx.NewSystemError("服务暂时不可用")
}
```

**状态**：CLOSED（正常）→ OPEN（快速失败）→ HALF-OPEN（探测恢复）

---

## 限流

### Token Bucket（分布式，跨实例）

```go
// ServiceContext 初始化
rds := redis.MustNewRedis(c.Redis)
limiter := limit.NewTokenLimiter(
    100,           // rate：每秒补充 100 个令牌
    100,           // burst：桶容量 100
    rds,
    "api-limiter", // key 前缀
)

// 使用
if !limiter.Allow() {
    return nil, errorx.NewBizError("请求过于频繁")
}
```

### Period Limiter（时间窗口配额）

```go
pl := limit.NewPeriodLimit(
    60,              // period：60 秒
    100,             // quota：每周期 100 次
    rds,
    "period-limiter",
)

// 按用户限流
key := fmt.Sprintf("user:%d", userId)
code, err := pl.Take(key)
switch code {
case limit.OverQuota:
    return nil, errorx.NewBizError("操作过于频繁，请稍后再试")
case limit.Allowed, limit.HitQuota:
    // 继续处理
}
```

---

## 负载保护（Shedding）

**仅在 `Mode: pro` 或 `Mode: pre` 下生效**，开发/测试环境自动关闭。

```yaml
# etc/api.yaml
Mode: pro # ✅ 生产环境开启负载保护
# Mode: dev  # 开发环境，负载保护关闭
```

```go
shedder := load.NewAdaptiveShedder(load.WithCpuThreshold(900)) // CPU 90%

promise, err := shedder.Allow()
if err != nil {
    // 系统过载，主动拒绝
    return nil, errorx.NewSystemError("系统繁忙，请稍后重试")
}
defer promise.Pass() // 请求完成后通知 shedder
```

---

## 重试（指数退避）

```go
import "github.com/zeromicro/go-zero/core/retry"

err := retry.Do(
    ctx,
    func() error { return callExternalAPI() },
    retry.WithAttempts(3),
    retry.WithDelay(time.Second),
    retry.WithBackoff(retry.BackoffExponential),
)
```

**注意**：只对幂等操作重试。支付、扣款等非幂等操作禁止自动重试。

---

## Worker Pool（批量任务并发控制）

```go
import "github.com/zeromicro/go-zero/core/threading"

// 最多 10 个并发 worker
workers := threading.NewTaskRunner(10)

for _, item := range items {
    item := item
    workers.Schedule(func() {
        if err := l.processItem(item); err != nil {
            l.Logger.Errorf("process item %d failed: %v", item.Id, err)
        }
    })
}
// Schedule 会阻塞直到有空闲 worker，天然背压
```

适用：批量导入、批量推送、大数据集处理。

---

## 外部 HTTP 调用

### 标准模式

struct 持有 `*http.Client`，构造时固定 Timeout，禁止使用 `http.DefaultClient`。

```go
type OpenAIProvider struct {
    client *http.Client
    apiKey string
    brk    breaker.Breaker
}

func NewOpenAIProvider(apiKey string) *OpenAIProvider {
    return &OpenAIProvider{
        client: &http.Client{Timeout: 30 * time.Second}, // 构造时固定
        apiKey: apiKey,
        brk:    breaker.NewBreaker(breaker.WithName("openai")),
    }
}
```

### 请求构建与响应处理

```go
func (p *OpenAIProvider) Call(ctx context.Context, payload any) (*Result, error) {
    bodyBytes, err := json.Marshal(payload)
    if err != nil {
        return nil, fmt.Errorf("marshal request: %w", err)
    }

    // 1. NewRequestWithContext 传入 ctx，确保上游取消可传播
    req, err := http.NewRequestWithContext(ctx, http.MethodPost, url, bytes.NewReader(bodyBytes))
    if err != nil {
        return nil, fmt.Errorf("create request: %w", err)
    }
    req.Header.Set("Content-Type", "application/json")
    req.Header.Set("Authorization", "Bearer "+p.apiKey)

    // 2. 熔断器包裹外部调用
    var result Result
    err = p.brk.DoWithAcceptableCtx(ctx, func() error {
        resp, err := p.client.Do(req)
        if err != nil {
            return fmt.Errorf("http request: %w", err)
        }
        defer resp.Body.Close()

        // 3. 状态码检查 → ReadAll → Unmarshal
        respBody, _ := io.ReadAll(resp.Body)
        if resp.StatusCode != http.StatusOK {
            return fmt.Errorf("api error %d: %s", resp.StatusCode, string(respBody))
        }
        return json.Unmarshal(respBody, &result)
    }, func(err error) bool {
        // 4xx 客户端错误不计入熔断失败率（属于业务错误）
        return isClientError(err)
    })

    if err != nil {
        return nil, err
    }
    return &result, nil
}
```

### 超时策略

| 场景                    | Timeout | 说明                     |
| ----------------------- | ------- | ------------------------ |
| 短链路（普通 REST API） | 2-5s    | 内部微服务、轻量三方接口 |
| 中链路（搜索/推荐）     | 5-15s   | Qdrant 查询、搜索引擎    |
| 长链路（LLM/Embedding） | 30-120s | OpenAI、大模型推理       |

- `http.Client.Timeout` 是**总超时**（含 DNS + 连接 + 读取）
- `ctx` 超时与 `Client.Timeout` 取较小值生效
- Worker 中长链路调用必须用独立 `context.WithTimeout(context.Background(), 120*time.Second)`

### 关键约束

- **禁止** `http.Get()` / `http.Post()` / `http.DefaultClient`（无超时控制）
- **必须** `http.NewRequestWithContext` 传入 ctx
- **必须** `defer resp.Body.Close()` 防连接泄漏
- **必须** 检查 `resp.StatusCode` 再 Unmarshal
- 熔断器 `acceptable` 函数中，4xx 标记为可接受（不触发熔断），5xx/超时触发熔断

---

## 并发安全清单

- [ ] 共享可变状态是否有锁保护
- [ ] map 并发读写是否用 `sync.Map` 或加锁
- [ ] goroutine 是否有退出机制（context/channel）
- [ ] 下游调用是否设置 timeout
- [ ] 热点 key 是否做了请求合并或限流
- [ ] 批量任务是否有并发上限

## 常见错误

| 错误                 | 现象                  | 修复                          |
| -------------------- | --------------------- | ----------------------------- |
| 循环内 RPC 调用      | N+1，P95 飙升         | 批量接口 + 本地 map 回填      |
| goroutine 无上限     | 高峰期 goroutine 暴涨 | Worker Pool 或信号量          |
| 异步复用请求 ctx     | 请求结束后任务被取消  | `context.Background()` + 超时 |
| 生产未配 `Mode: pro` | 负载保护不生效        | yaml 配置 `Mode: pro`         |
| 非幂等操作重试       | 重复扣款/重复写入     | 只对幂等操作启用重试          |
