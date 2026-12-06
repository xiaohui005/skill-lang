# MCP 开发规范

## 架构概览

MCP Server（`app/mcp/`）是 AI 助手与后端服务的桥接层，通过 SSE 协议对外提供三种能力：

| 能力 | 描述 | 方向 |
|------|------|------|
| **Tools** | 可执行函数 | 客户端调用服务端 |
| **Resources** | 只读数据访问 | 客户端读取服务端 |
| **Prompts** | 预定义模板 | 客户端获取服务端 |

> MCP 错误码见 @resources/error.md

---

## Tool 开发

### 结构定义

```go
type Tool struct {
    Name        string      // snake_case
    Description string      // AI 用于理解用途，见下方规范
    InputSchema InputSchema
    Handler     ToolHandler
}
type ToolHandler func(ctx context.Context, args map[string]any) (any, error)
```

### Description 编写规范

| 要素 | 示例 |
|------|------|
| 功能描述 | "根据条件搜索用户列表" |
| 参数说明 | "支持关键词、状态筛选" |
| 返回说明 | "返回用户列表和分页信息" |
| 限制说明 | "最多返回 100 条" |

### InputSchema 注意事项

> Handler 接收的 `args` 是 JSON 反序列化后的 `map[string]any`，数字类型是 `float64`，需手动转 `int64`。参数提取工具函数见 `app/mcp/internal/tools/extract.go`。

### Handler 模式

```go
// 基础模式
Handler: func(ctx context.Context, args map[string]any) (any, error) {
    userId, err := ExtractInt64(args, "user_id", true)
    if err != nil {
        return nil, err
    }
    return svcCtx.UserRpc.GetUser(ctx, &pb.GetUserReq{UserId: userId})
}

// 带分页
Handler: func(ctx context.Context, args map[string]any) (any, error) {
    page, _ := ExtractInt64(args, "page", false)
    if page == 0 { page = 1 }
    pageSize, _ := ExtractInt64(args, "page_size", false)
    if pageSize == 0 { pageSize = 20 }
    if pageSize > 100 { pageSize = 100 }
    // ...
}
```

### 代码组织

```go
// internal/tools/user.go — 按业务模块拆分
func RegisterUserTools(server mcp.McpServer, svcCtx *svc.ServiceContext) {
    server.RegisterTool(GetUserInfoTool(svcCtx))
    server.RegisterTool(SearchUserTool(svcCtx))
}

// internal/register/tool_register.go — 统一注册入口
func RegisterTools(server mcp.McpServer, svcCtx *svc.ServiceContext) {
    tools.RegisterUserTools(server, svcCtx)
    tools.RegisterOrderTools(server, svcCtx)
}
```

---

## Resource 开发

```go
type Resource struct {
    URI      string          // 唯一标识，如 /docs/api
    Name     string
    MimeType string          // text/markdown | application/json | text/plain
    Handler  ResourceHandler
}
type ResourceHandler func(ctx context.Context) (ResourceContent, error)

// 动态资源（调用 RPC）
func UserStatsResource(svcCtx *svc.ServiceContext) mcp.Resource {
    return mcp.Resource{
        URI: "/stats/users", MimeType: "application/json",
        Handler: func(ctx context.Context) (mcp.ResourceContent, error) {
            stats, err := svcCtx.UserRpc.GetUserStats(ctx, &pb.GetUserStatsReq{})
            if err != nil {
                return mcp.ResourceContent{}, errors.Wrap(err, "获取用户统计失败")
            }
            jsonData, _ := json.Marshal(stats)
            return mcp.ResourceContent{Text: string(jsonData)}, nil
        },
    }
}

// 注册
func RegisterResources(server mcp.McpServer, svcCtx *svc.ServiceContext) {
    server.RegisterResource(resources.UserStatsResource(svcCtx))
}
```

**URI 命名**：`/docs/` 文档、`/stats/` 统计、`/config/` 配置。

---

## Prompt 开发

```go
type Prompt struct {
    Name        string // snake_case，唯一标识
    Description string
    Content     string // 支持 {{变量}} 语法
}

// 注册
func RegisterPrompts(server mcp.McpServer) {
    server.RegisterPrompt(prompts.CodeReviewPrompt())
}
```

**设计规范**：变量用有意义名称（`{{user_name}}` 而非 `{{x}}`），内容用 Markdown 结构化，明确指定输出格式。

---

## 设计模式

### 模式选择

| 场景 | 模式 | 说明 |
|------|------|------|
| 多数据源整合 | 聚合器 | `mr.Finish` 并发获取，合并为单一响应 |
| 列表查询 | 分页迭代器 | 返回 `has_more` 供 AI 判断是否继续 |
| 流程操作 | 状态机 | 校验状态转换合法性，防止非法操作 |
| 高频只读 | 缓存代理 | 本地缓存 + TTL，减少后端压力 |

### 聚合器模式

多数据源合并为单一 Tool，减少 AI 调用次数。适用：Dashboard、用户画像、综合报表。

```go
Handler: func(ctx context.Context, args map[string]any) (any, error) {
    userId, _ := ExtractInt64(args, "user_id", true)
    var user *pb.User
    var orders *pb.OrderStats
    err := mr.Finish(
        func() error { user, err = svcCtx.UserRpc.GetUser(ctx, ...); return err },
        func() error { orders, err = svcCtx.OrderRpc.GetStats(ctx, ...); return err },
    )
    if err != nil { return nil, err }
    return map[string]any{"user": user, "orders": orders}, nil
}
```

### 分页迭代器模式

返回 `has_more` 供 AI 判断是否继续翻页。

```go
// 多查一条判断是否有更多
resp, _ := svcCtx.OrderRpc.Search(ctx, &pb.SearchReq{PageSize: pageSize + 1})
hasMore := len(resp.Orders) > int(pageSize)
if hasMore { resp.Orders = resp.Orders[:pageSize] }
return map[string]any{"orders": resp.Orders, "has_more": hasMore}, nil
```

### 状态机模式

防止非法状态转换。

```go
var orderTransitions = map[string][]string{
    "pending": {"paid", "cancelled"},
    "paid":    {"shipped", "refunding"},
}

// 校验
allowed := orderTransitions[order.Status]
if !contains(allowed, newStatus) {
    return nil, fmt.Errorf("无法从 %s 转换到 %s，允许：%v", order.Status, newStatus, allowed)
}
```

### 缓存代理模式

高频只读查询加本地缓存（`sync.RWMutex` + double-check locking），减少后端压力。缓存键为请求参数哈希，TTL 建议 5 分钟。

---

## 测试

### MCP Inspector

```bash
npx @anthropic/mcp-inspector http://localhost:8081/sse
```

### 检查清单

- [ ] `initialize` 返回正确 capabilities
- [ ] `tools/list` 返回所有注册 Tool
- [ ] `tools/call` 正确执行并返回结果
- [ ] 参数验证错误返回 -32602
- [ ] 超时处理正常

> 注意：单元测试中 `args` 的数字类型需传 `float64`（模拟 JSON 反序列化行为）。
