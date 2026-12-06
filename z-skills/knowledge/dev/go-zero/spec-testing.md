## 测试规范

**必须写测试：** RPC Logic 业务逻辑、Model 自定义方法、Worker Handler、`internal/` 和 `pkg/` 工具函数、涉及金额/权限/幂等的关键路径。

**可以跳过：** API Logic（纯协议转换）、MCP Tool（仅转发 RPC）、goctl 自动生成的代码。

## 文件组织

测试文件 `*_test.go` 与被测文件同目录。命名：`TestXxx`（功能）、`BenchmarkXxx`（性能）。
测试辅助代码统一放 `internal/testx/`，禁止在业务包中放通用 test helper。

```
app/rpc/internal/logic/hive/
  search_logic.go
  search_logic_test.go

internal/tools/
  type_converts.go
  type_converts_test.go
```

## 集成测试（testx）

`internal/testx` 提供环境初始化，适用于需要真实 MySQL / Redis / 外部服务的场景。

```go
var testSvcCtx *svc.ServiceContext

func TestMain(m *testing.M) {
    var c config.Config
    // 路径相对于项目根目录（自动向上查找 go.mod）
    testx.InitTestEnv(".env.test", "app/rpc/etc/hive-test.yaml", &c)
    testSvcCtx = svc.NewServiceContext(c)
    os.Exit(m.Run())
}

func TestSearch_Normal(t *testing.T) {
    logic := NewSearchLogic(context.Background(), testSvcCtx)
    resp, err := logic.Search(&hive.SearchReq{
        Query: "go-zero 错误处理", TenantId: 1, Limit: 10,
    })
    assert.NoError(t, err)
    assert.NotNil(t, resp)
}
```

注意事项：
- `.env.test` 存放测试环境连接信息，**禁止提交到 Git**
- 集成测试执行慢，只在需要验证完整数据流时使用
- 用 `TestMain` 做一次性初始化，避免每个用例重复建连

## 单元测试模式

### 表驱动测试

所有多场景测试必须用表驱动（go-zero 社区标准模式）：

```go
func TestTimeWeight(t *testing.T) {
    now := time.Now()
    tests := []struct {
        name      string
        createdAt time.Time
        wantMin, wantMax float64
    }{
        {"刚创建权重接近1", now, 0.99, 1.0},
        {"90天半衰期约0.5", now.Add(-90 * 24 * time.Hour), 0.49, 0.51},
        {"180天约0.25", now.Add(-180 * 24 * time.Hour), 0.24, 0.26},
    }
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            got := timeWeight(tt.createdAt, now)
            assert.GreaterOrEqual(t, got, tt.wantMin)
            assert.LessOrEqual(t, got, tt.wantMax)
        })
    }
}
```

### RPC Logic 测试

ServiceContext 是普通 struct，直接赋值接口实现即可，不需要框架级 mock：

```go
func TestSearchLogic_EmptyQuery(t *testing.T) {
    svcCtx := &svc.ServiceContext{
        MemoriesModel: &mockMemoriesModel{}, // 只填充本次测试需要的字段
    }
    logic := NewSearchLogic(context.Background(), svcCtx)
    _, err := logic.Search(&hive.SearchReq{Query: ""})
    assert.Error(t, err)
}
```

### API Logic 测试

Mock RPC client（goctl 生成的 `hive.Hive` 是 interface）：

```go
type mockHiveRpc struct {
    hive.Hive // 嵌入接口，未实现方法会 panic（快速暴露意外调用）
}

func (m *mockHiveRpc) Search(ctx context.Context, in *hive.SearchReq, opts ...grpc.CallOption) (*hive.SearchResp, error) {
    return &hive.SearchResp{Items: []*hive.SearchItem{{Id: 1, Title: "test"}}, Total: 1}, nil
}
```

> 大多数情况下 API Logic 测试价值不高，优先测 RPC Logic。

### Model 自定义方法测试

两种方式：

- **sqlmock** — 纯 SQL 逻辑验证：

```go
func TestUpdateHitCount(t *testing.T) {
    db, mock, _ := sqlmock.New()
    defer db.Close()
    mock.ExpectExec("UPDATE .* SET hit_count").
        WithArgs(uint64(42)).
        WillReturnResult(sqlmock.NewResult(0, 1))
    conn := sqlx.NewSqlConnFromDB(db)
    // 构造 model 并测试...
}
```

- **testx 集成测试** — 涉及 cache key 失效逻辑时，sqlmock 无法覆盖，必须走真实依赖。

### Worker Handler 测试

通过构造 `*asynq.Task` 测试 `asynq.HandlerFunc`：

```go
func TestExtractKnowledgeHandler(t *testing.T) {
    payload, _ := json.Marshal(map[string]any{
        "outbox_id": 1, "tenant_id": 100,
        "payload": json.RawMessage(`{"sync_log_id": 42}`),
    })
    task := asynq.NewTask("extract_knowledge", payload)
    svcCtx := &svc.ServiceContext{
        SyncLogsModel: &mockSyncLogsModel{},
        MemoriesModel: &mockMemoriesModel{},
    }
    err := ExtractKnowledgeHandler(svcCtx)(context.Background(), task)
    assert.NoError(t, err)
}
```

## Mock 策略

### 手写 mock vs gomock

| 场景 | 方式 | 理由 |
|------|------|------|
| 被调用方法 <5 个 | 手写 struct | 简单直接，无依赖 |
| 方法多且需验证调用次数 | gomock/mockgen | 自动生成，支持断言 |
| 只测错误路径 | 手写，返回固定 error | 一行搞定 |

### 可 mock 的接口

- `hive.Hive` — RPC client（goctl 生成）
- `model.MemoriesModel` / `SyncLogsModel` / `TaskOutboxModel` — 数据层
- `model.TenantsModel` / `EmployeesModel` — 租户/员工数据
- `embedding.Provider` — Embedding 服务

### 何时用真实依赖

以下场景使用 testx 集成测试而非 mock：
- SQL 查询条件拼接（squirrel builder）正确性
- Redis 缓存失效逻辑
- 事务回滚行为

## Benchmark 测试

仅在以下情况编写：两种实现需要数据支撑选型、性能敏感路径（评分计算等）、序列化方案对比。

```go
func BenchmarkRoundToDecimal_String(b *testing.B) {
    for i := 0; i < b.N; i++ { RoundToDecimal(3.14159265359, 2) }
}
func BenchmarkRoundToDecimal_Math(b *testing.B) {
    for i := 0; i < b.N; i++ { roundToDecimalMath(3.14159265359, 2) }
}
```

```bash
go test -bench=. -benchmem ./internal/tools/
```

## 测试覆盖要求

### 最低覆盖路径

每个被测函数至少覆盖：

| 路径 | 说明 |
|------|------|
| 正常流程 | 合法输入，期望输出 |
| 参数错误 | 空值、越界、非法格式 |
| 数据不存在 | 查询返回空/ErrNotFound |
| 下游失败 | Model 返回 error、RPC 调用失败 |

### 特殊场景

- **幂等操作**：覆盖重复调用（如 Sync 同一 session 两次）
- **事务操作**：覆盖部分失败回滚（如 Supersede 中插入成功但标记旧条目失败）
- **并发安全**：涉及 goroutine 的逻辑，验证不会 panic

```bash
go test -coverprofile=coverage.out ./app/rpc/internal/logic/...
go tool cover -html=coverage.out
```

## 常见错误

### 测试依赖执行顺序

```go
// 错误：Test2 依赖 Test1 创建的数据
func TestCreateMemory(t *testing.T) { /* 插入 id=1 */ }
func TestSearchMemory(t *testing.T) { /* 假设 id=1 存在 */ }

// 正确：每个测试自包含，setup → test → cleanup
```

`go test` 不保证执行顺序，加 `-shuffle=on` 可主动暴露此类问题。

### 测试用例间共享可变状态

```go
// 错误：包级变量被多个测试修改
var globalCounter int
func TestA(t *testing.T) { globalCounter++ }
func TestB(t *testing.T) { assert.Equal(t, 0, globalCounter) } // 可能失败

// 正确：每个测试用局部变量，t.Parallel() 时确保无共享写入
```

### 忘记 cleanup

```go
// 错误：集成测试写入真实数据但不清理，数据残留影响其他测试
func TestInsertMemory(t *testing.T) {
    result, _ := model.Insert(ctx, data)
    assert.NotNil(t, result)
}

// 正确：用 t.Cleanup 注册清理
func TestInsertMemory(t *testing.T) {
    result, _ := model.Insert(ctx, data)
    id, _ := result.LastInsertId()
    t.Cleanup(func() { model.Delete(ctx, uint64(id)) })
    assert.NotNil(t, result)
}
```

### Mock 返回零值导致空指针

```go
// 错误：返回 nil, nil 导致调用方解引用 panic
func (m *mockModel) FindOne(ctx context.Context, id uint64) (*model.Memories, error) {
    return nil, nil
}
// 正确：要么返回有效对象，要么返回 error
func (m *mockModel) FindOne(ctx context.Context, id uint64) (*model.Memories, error) {
    return nil, model.ErrNotFound
}
```

### 在 goroutine 中使用 t.Fatal

```go
// 错误：goroutine 中调用 t.Fatal 会 panic 而非终止测试
go func() { t.Fatal("something wrong") }()

// 正确：用 channel 或 errgroup 收集错误，在主 goroutine 断言
```
