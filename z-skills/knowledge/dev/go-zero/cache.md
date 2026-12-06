# Go-Zero 缓存集成（goctl-gen Model + go-zero 项目特异约束）

> Redis 通用规范（Key 命名 / TTL / 分布式锁 / 击穿穿透雪崩 / Cluster hash tag）已迁出至独立知识库 `../redis/`。
>
> 本文仅保留 **go-zero 项目特异**部分：goctl-gen Model 缓存约束 + 项目级 Redis Key 前缀约定 + 与一致性 / 弹性策略的交叉引用。

## 1. 适用范围

- go-zero 框架下使用 `goctl model -c` 自动生成的 Model 层缓存
- 项目级 Redis Key 前缀约束（如 `{app}:` 前缀）
- 与 go-zero `consistency.md` / `resilience.md` 的协同

通用 Redis Key 命名 / TTL / 分布式锁 / 击穿穿透雪崩处理 → 见 `../redis/`。

## 2. 项目级 Key 前缀约定

通用 Key 命名格式 `{biz}:{module}:{entity}:{id}[:{suffix}]` 见 `../redis/operations.md`。

go-zero 项目级约束：

- **业务前缀统一使用项目短名 `{app}:`**（在项目 `CLAUDE.md` / `AGENTS.md` 钉死，防止跨项目共享 Redis 时 key 冲突）
- 模块前缀按 RPC 服务名（如 `{app}:user:` / `{app}:order:` / `{app}:lock:`）
- 自定义缓存 key 必须使用独立前缀（如 `{app}:*` 或 `biz:*`），与 goctl-gen 自动 key 区分

示例：

- `app:user:profile:123`
- `app:order:list:tenant:1001:page:1`
- `app:lock:sync:tenant:1001`

## 3. goctl-gen Model 缓存约束（go-zero 特异）

- **Model 层缓存优先使用 goctl-gen 生成能力（`-c`）**：
  - `goctl model mysql ddl -src "..." -dir ./model -c`
  - 自动生成 cache 版本的 Model（`*_model_gen.go`）
  - 框架自动处理：FindOne / Update / Delete 时缓存失效
- **自定义缓存 key 必须使用独立前缀**（如 `biz:*`），不与 goctl-gen 默认 key 命名空间冲突
- **禁止手写与 goctl-gen 自动 key 相同前缀**：goctl-gen 用 `cache:{table}:{primaryField}:` 命名空间，业务侧禁用此前缀
- **不要修改 goctl 生成的 customized 区域**之外的代码（违反红线 #1 — 见 `red-lines.md`）

## 4. 与 go-zero 其他知识的交叉引用

| 关注点 | 文档 |
|---|---|
| 通用 Redis Key 命名 / TTL / 锁 / 击穿穿透雪崩 | `../redis/` |
| 缓存一致性策略（延迟双删 / 版本号 / 失败补偿）| `./consistency.md` |
| 并发热点防护（SingleFlight / 限流 / breaker）| `./resilience.md` |
| Redis 配置（go-zero etc/ yaml）| `../redis/basics.md` (## 配置模板) |
