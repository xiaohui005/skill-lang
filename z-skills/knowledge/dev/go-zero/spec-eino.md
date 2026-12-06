# Eino AI 应用开发规范

> Eino（github.com/cloudwego/eino）在 go-zero 项目中的集成与使用规范。替代项目现有的原生 HTTP AI 调用代码。

## 架构概览

```mermaid
flowchart TD
    API[API 服务] -->|gRPC| RPC[RPC 服务]
    MCP[MCP Server] -->|gRPC| RPC
    RPC -->|Eino 组件| AI[pkg/ai/]
    Worker[Worker 服务] -->|Eino 组件| AI
    AI --> CM[ChatModel]
    AI --> EMB[Embedding]
```

Eino 组件只在 RPC Logic 和 Worker Logic 中使用，不在 API 层直接调用。

**包组织**：`pkg/ai/` 放 Eino 组件初始化（chatmodel.go / embedding.go / tool.go），业务层通过 ServiceContext 注入，禁止在 Logic 中直接构造。

**依赖**：

```
github.com/cloudwego/eino
github.com/cloudwego/eino-ext/components/model/openai
github.com/cloudwego/eino-ext/components/embedding/openai
```

## 组件使用

### ChatModel

```go
// pkg/ai/chatmodel.go
import "github.com/cloudwego/eino-ext/components/model/openai"

func NewChatModel(ctx context.Context, c AIConfig) (model.ChatModel, error) {
    return openai.NewChatModel(ctx, &openai.ChatModelConfig{
        APIKey:  c.ApiKey,
        BaseURL: c.BaseURL,
        Model:   c.Model,
    })
}
```

同步调用（Generate）：

```go
resp, err := cm.Generate(ctx, []*schema.Message{
    schema.SystemMessage("你是知识提取专家。"),
    schema.UserMessage(prompt),
})
// resp.Content 即为 LLM 返回文本
```

流式调用（Stream）：

```go
stream, err := cm.Stream(ctx, messages)
if err != nil { return err }
defer stream.Close()
for {
    chunk, err := stream.Recv()
    if err == io.EOF { break }
    if err != nil { return err }
    fmt.Print(chunk.Content)
}
```

BindTools：

```go
toolInfos := make([]*schema.ToolInfo, 0, len(tools))
for _, t := range tools {
    info, _ := t.Info(ctx)
    toolInfos = append(toolInfos, info)
}
_ = cm.BindTools(toolInfos)
```

### Embedding

替代项目现有 `pkg/embedding/Provider` 接口。

```go
import eoai "github.com/cloudwego/eino-ext/components/embedding/openai"

func NewEmbedder(ctx context.Context, c AIConfig) (embedding.Embedder, error) {
    return eoai.NewEmbedder(ctx, &eoai.EmbeddingConfig{
        APIKey: c.ApiKey, Model: c.Model,
    })
}
// 使用：vectors, err := embedder.EmbedStrings(ctx, texts)
```

| 现有接口 | Eino 接口 |
|---------|-----------|
| `Provider.Embed(ctx, text)` | `embedder.EmbedStrings(ctx, []string{text})` |
| `Provider.EmbedBatch(ctx, texts)` | `embedder.EmbedStrings(ctx, texts)` |
| `Provider.Dimension()` | 从配置读取，Eino 无直接对应 |

> 注意：Eino 返回 `[][]float64`，Qdrant 期望 `[]float32`，迁移时需类型转换。

### Retriever + Indexer（RAG）

项目当前使用 `pkg/qdrantx/Client` 直接操作 Qdrant，已覆盖 Upsert/Search/Delete 带业务 filter。**短期保留现有代码，仅替换 Embedding 调用**。当 eino-ext 提供稳定 Qdrant 实现后，可迁移到 Eino Retriever/Indexer 以统一进 Chain/Graph 编排。

### Tool 定义

将业务能力包装为 Eino Tool，供 Agent 调用：

```go
type MemorySearchTool struct{ svcCtx *svc.ServiceContext }

func (t *MemorySearchTool) Info(ctx context.Context) (*schema.ToolInfo, error) {
    return &schema.ToolInfo{
        Name: "search_memory",
        Desc: "搜索知识库中的记忆条目",
        ParamsOneOf: schema.NewParamsOneOfByParams(map[string]*schema.ParameterInfo{
            "query":  {Type: "string", Desc: "搜索关键词", Required: true},
            "top_k":  {Type: "integer", Desc: "返回条数"},
        }),
    }, nil
}

func (t *MemorySearchTool) InvokableRun(
    ctx context.Context, argumentsInJSON string, opts ...tool.Option,
) (string, error) {
    var args struct{ Query string `json:"query"`; TopK int `json:"top_k"` }
    if err := json.Unmarshal([]byte(argumentsInJSON), &args); err != nil {
        return "", err
    }
    results, err := t.svcCtx.QdrantClient.Search(ctx, /* ... */)
    if err != nil { return "", err }
    data, _ := json.Marshal(results)
    return string(data), nil
}
```

关键点：`ParamsOneOf` 的 key 必须与 `InvokableRun` 解析的 JSON field 完全一致。

### Prompt Template

替代硬编码的 `fmt.Sprintf` 拼接（如 `pkg/extractor/prompt.go`）：

```go
tpl := prompt.FromMessages(schema.FString,
    schema.SystemMessage("你是{role}。项目：{project}"),
    schema.MessagesPlaceholder("history", false),
    schema.UserMessage("{task}"),
)
messages, err := tpl.Format(ctx, map[string]any{
    "role": "知识提取专家", "project": project,
    "task": content, "history": historyMessages,
})
```

## 编排模式

### Chain（线性流水线）

适用：简单顺序调用，无分支。项目场景：Query -> Rewrite -> Embed -> Search。

```go
chain := compose.NewChain[[]*schema.Message, *schema.Message]()
chain.
    AppendChatModel(chatModel).
    AppendLambda(compose.InvokableLambda(postProcess))
runner, err := chain.Compile(ctx)
result, err := runner.Invoke(ctx, inputMessages)
```

### Graph（有状态 DAG）

适用：Agent + Tool Calling，需要条件分支和循环。

```go
type agentState struct{ Messages []*schema.Message }

g := compose.NewGraph[[]*schema.Message, *schema.Message](
    compose.WithGenLocalState(func(ctx context.Context) *agentState {
        return &agentState{}
    }),
)
_ = g.AddChatModelNode("model", chatModel, compose.WithStatePreHandler(preHandler))
_ = g.AddToolsNode("tools", toolsNode)
_ = g.AddEdge(compose.START, "model")
_ = g.AddEdge("tools", "model")

// StreamGraphBranch：基于流首包决策，低延迟
branch := compose.NewStreamGraphBranch(
    func(_ context.Context, sr *schema.StreamReader[*schema.Message]) (string, error) {
        defer sr.Close()
        msg, err := sr.Recv()
        if err != nil { return "", err }
        if len(msg.ToolCalls) == 0 { return compose.END, nil }
        return "tools", nil
    }, map[string]bool{"tools": true, compose.END: true},
)
_ = g.AddBranch("model", branch)
agent, err := g.Compile(ctx, compose.WithMaxRunSteps(10)) // 必须设置上限
```

### Workflow（字段映射）

适用：并行节点 + 结果合并。使用 `MapFields` 做字段级数据传递。

### 编排选择指南

| 场景 | 推荐 | 理由 |
|------|------|------|
| 知识提取（Prompt -> LLM -> Parse） | Chain | 线性无分支 |
| 查询改写 -> 搜索 | Chain | 顺序流水线 |
| Agent + Tool Calling | Graph | 条件分支 + 循环 |
| 多路并行搜索 + 合并 | Workflow | 并行 + 字段映射 |

## Callback 系统

与 go-zero logx 集成，用于日志和耗时监控：

```go
handler := callbacks.NewHandlerBuilder().
    OnStartFn(func(ctx context.Context, info *callbacks.RunInfo, input callbacks.CallbackInput) context.Context {
        logx.WithContext(ctx).Infow("eino start", logx.Field("node", info.Name))
        return ctx
    }).
    OnEndFn(func(ctx context.Context, info *callbacks.RunInfo, output callbacks.CallbackOutput) context.Context {
        logx.WithContext(ctx).Infow("eino end", logx.Field("node", info.Name))
        return ctx
    }).
    OnErrorFn(func(ctx context.Context, info *callbacks.RunInfo, err error) context.Context {
        logx.WithContext(ctx).Errorw("eino error", logx.Field("node", info.Name), logx.Field("err", err))
        return ctx
    }).Build()

// 注入
result, err := runner.Invoke(ctx, input, compose.WithCallbacks(handler))
```

## 与 go-zero 集成

### Config 结构体

```go
type AIConfig struct {
    ApiKey      string
    BaseURL     string  `json:",optional"`
    Model       string
    Temperature float32 `json:",optional"`
    MaxTokens   int     `json:",optional"`
}

type Config struct {
    zrpc.RpcServerConf
    AI        AIConfig  // ChatModel 配置
    Embedding AIConfig  // Embedding 配置
    // ... 现有字段
}
```

### ServiceContext 注入

```go
type ServiceContext struct {
    Config    config.Config
    ChatModel model.ChatModel
    Embedder  embedding.Embedder
    // ... 其他字段
}

func NewServiceContext(c config.Config) *ServiceContext {
    ctx := context.Background()
    cm, err := ai.NewChatModel(ctx, c.AI)
    if err != nil { log.Fatalf("init chatmodel: %v", err) }
    emb, err := ai.NewEmbedder(ctx, c.Embedding)
    if err != nil { log.Fatalf("init embedder: %v", err) }
    return &ServiceContext{Config: c, ChatModel: cm, Embedder: emb}
}
```

### 错误处理

Eino 错误统一转换为项目 errorx：

```go
func wrapAIError(err error) error {
    if err == nil { return nil }
    if errors.Is(err, context.DeadlineExceeded) || errors.Is(err, context.Canceled) {
        return errorx.NewBizError("AI 服务超时，请稍后重试")
    }
    return errorx.NewBizError("AI 服务异常")
}
```

## 常见错误

**忘记 `defer stream.Close()`** — Stream 必须关闭，否则 goroutine 泄漏。

**Tool 参数名不一致** — `ParamsOneOf` 的 key（如 `"top_k"`）必须与 `InvokableRun` 中 JSON unmarshal 的 field tag 完全匹配。

**Graph 编译未检查 error** — `g.Compile()` 的 error 必须处理，忽略会导致运行时 panic。

**未设置 MaxRunSteps** — Graph Agent 必须 `compose.WithMaxRunSteps(N)`，否则 LLM 持续产生 ToolCalls 时无限循环。

**Embedding 类型差异** — Eino 返回 `[]float64`，Qdrant 期望 `[]float32`，需显式转换：

```go
func toFloat32(v []float64) []float32 {
    r := make([]float32, len(v))
    for i, f := range v { r[i] = float32(f) }
    return r
}
```
