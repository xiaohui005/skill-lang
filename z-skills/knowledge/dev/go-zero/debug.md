# Go-Zero 后端系统性调试指南

> 热修复分支必读。铁律：**没有完成根因调查，不得提出修复方案。**

## 四阶段流程

### 第一阶段：根因调查

**1. 仔细阅读错误信息**

```bash
# API 错误：检查 HTTP 状态码 + 响应体
curl -v http://localhost:8888/api/v1/xxx

# RPC 错误：检查 gRPC 状态码 + 错误消息
# 常见：codes.Internal = 逻辑层 panic，codes.NotFound = 数据层返回 nil

# Worker 错误：检查 asynq dashboard 或日志
# 关注：task type、payload、retry count、last error
```

完整读堆栈跟踪，注意文件路径和行号。Go 的 panic 堆栈从下往上读——最底部是触发点。

**2. 稳定重现**

- API Bug → 用 curl/Postman 构造请求，确认每次都能触发
- Worker Bug → 检查队列中是否有对应 task，手动 enqueue 一次观察
- 偶发 Bug → 检查是否与并发/时序有关（加 log 带 trace_id 观察）

**3. 检查近期变更**

```bash
git log --oneline -10
git diff HEAD~3 -- app/rpc/internal/logic/ app/api/internal/logic/
```

重点关注：.api / .proto 文件变更后是否重新 goctl 生成、Model 变更后是否重新生成。

**4. 追踪数据流（Go-Zero 层级）**

```
请求进入 → Handler → API Logic → RPC Client → RPC Logic → Manager → Model → DB
```

在每层边界加 `logx.Infof` 记录输入输出，确定数据在哪一层出错：

| 症状 | 先查哪层 |
|------|---------|
| 返回 400 参数错误 | Handler 层参数绑定（检查 .api 定义 vs 请求体） |
| 返回 500 但 RPC 正常 | API Logic 层的 types ↔ proto 转换 |
| RPC 返回错误 | RPC Logic 层的业务验证或 Model 调用 |
| 数据写入不完整 | Manager 事务是否 rollback、是否漏了表 |
| 查询结果不符预期 | Model 的 SQL 条件（打印 squirrel 生成的 SQL） |
| 缓存与 DB 不一致 | 写操作后是否主动失效缓存 |

### 第二阶段：模式分析

- 在项目中找到**相似的、已正常工作的**接口/逻辑作为参考
- 逐行对比差异：字段名大小写、类型转换、错误处理、ServiceContext 注入
- 检查 goctl 生成的 `*_gen.go` 是否与 .api / .proto 一致

### 第三阶段：假设验证

- 形成单一假设："我认为 X 是根因，因为 Y"
- 做最小化修改验证（一次只改一个变量）
- 无效 → 形成新假设，不要在上面叠加更多修改

### 第四阶段：实施修复

- 修复根因位置，不在症状处打补丁
- 修复后运行 `go test ./...` 验证无回归
- 确认修复后再勾选 tasks.md

## 3 次修复失败 → 上报

如果尝试 3 次修复都没解决，**停下来**告知用户：
- 列出已尝试的 3 种修复及结果
- 说明当前根因判断
- 建议是否需要转入消费架构文档分支重新评估设计

## Go-Zero 常见陷阱

| 现象 | 常见根因 |
|------|---------|
| Handler 正常但返回空数据 | API Logic types → proto 转换遗漏字段 |
| goctl 生成后编译报错 | .api 语法错误（缺 import、type 重名） |
| RPC 调用超时 | ServiceContext 未注入 RPC client，或 etcd 未注册 |
| 事务部分提交 | Manager 的 TransactCtx 内某步 error 被吞（`_ = err`） |
| 缓存穿透 | Model 查询 nil 结果未缓存空值 |
| Worker 反复重试 | panic 未 recover 导致 asynq 认为处理失败 |
