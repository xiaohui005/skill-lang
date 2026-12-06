# Go-Zero Review 检查清单


## 反方视角自检

每次大块改动前问自己：
1. **AI 自判 vs 用户声明**：本次"小改动"是用户明文 `--lite` 还是 AI 自判？后者违规（红线 #7）。
2. **goctl 模板路径自核**：用户声称"已配置过模板路径"是否替代了 grep CLAUDE.md / AGENTS.md 实际输出？后者违规。
3. **resp 格式契约**：新增 Resp 是否含 `Success bool` + `Data` + `Total`（List 类）？显式赋值 `Success: true`？前端依赖此剥 data。
4. **复用真假**：B 层规划提案中声明的 will_reuse symbol 是否真实落地？grep 命中率 < 80% 视为敷衍。

## code-reviewer 审阅清单（Go-Zero 专项）

> 完整收口审查流程与 10 项门禁见 `../../../skills/z-execute/SKILL.md` `§ 收口审查` 与 `../../../conventions/mechanism-gate.md`。

### 层级纪律

- [ ] API Logic 中是否包含业务验证 / 数据查询 / 写操作 / 事务 → **违规**，移入 RPC Logic（只读数据组装 = 调多个已有 RPC + 格式转换属于 API Logic）
- [ ] 新增的 RPC 方法是否仅为单个 API 做只读聚合 → **违规**，改为 API Logic 组合已有 RPC（新增 RPC 标准：原子、可复用、有明确数据所有权）
- [ ] Handler 中是否包含逻辑处理 → **违规**，Handler 只做参数绑定和调用 Logic
- [ ] 是否有手动创建的 handler、types、`*_gen.go` 文件 → **违规**，用 goctl 生成

### 响应契约（DataResponseBean）

- [ ] 新增 Resp 类型是否缺少 `Success bool` → **Major**（前端 useRequest 依赖此字段剥 data）
- [ ] List 类 Resp 是否缺少 `Data []Item` 或 `Total int64` → **Major**
- [ ] Get 类 Resp 是否缺少 `Data <Info>` → **Major**
- [ ] API Logic 返回 Resp 时是否显式设置 `Success: true` → **Major**（零值 `false` 会被前端识别为业务错误）

### 代码生成合规

- [ ] 新增接口是否通过 goctl 生成 handler/logic
- [ ] 新增 RPC 方法是否通过 goctl 生成 server/client
- [ ] DDL 变更后是否重新生成了 Model

### 错误处理

- [ ] 错误是否统一使用 `errorx` 构造（而非裸 `errors.New` / `fmt.Errorf`）
- [ ] HTTP 响应是否通过 `responsex` 包裹（而非直接写 JSON）
- [ ] 是否有未处理的 `err`（`_ =` 丢弃错误 → 违规）

### 事务与数据一致性

- [ ] spec 机制清单中要求的事务是否在指定位置实现
- [ ] 是否出现清单外的事务 / 锁 / 重试 / 缓存（按 `../../../conventions/mechanism-gate.md` 判定为多余 → Major）
- [ ] 事务内是否有远程 RPC / HTTP 调用，事务失败是否返回 error
- [ ] 是否有 N+1 查询（循环体内调用 Model 方法）→ 改为批量查询

### 依赖注入

- [ ] 新增的 Model / RPC 客户端是否已在 `ServiceContext` 中注册
- [ ] 新增配置字段是否已在 `Config` 结构体中定义

### 安全

- [ ] 日志中是否有未脱敏的手机/身份证/密码
- [ ] SQL 条件是否来自用户输入但未做参数化（SQL 注入风险）
- [ ] 新接口是否确认了鉴权（有意公开的接口需注释说明）

## 问题分级

| 级别 | 定义 | 处理方式 |
|------|------|---------|
| **Major** | 层级纪律违规、该加的事务缺失、清单外的多余机制、N+1 查询 | 直接修复，重新 review |
| **Minor** | 代码风格、错误消息不够清晰 | 直接修复 |

## 自检协议（变更后必跑）

### L1 每次必做

```bash
go build ./...
go vet ./...
```

不写单元测试；验收走 spec §8 的 live E2E（见 `../../../conventions/habits.md`）。

### L2 按场景触发

- 涉及 DB 迁移：正向/回滚脚本至少在测试环境 dry-run
- 涉及鉴权：补安全负向用例（未登录、越权、非法输入）
- 涉及缓存一致性：说明失效策略与并发风险

### L3 high/critical 必做

- 给出回滚触发条件与执行步骤
- 标注未消除风险与观测指标
- 指定发布后观察窗口（如 30 分钟）

### 自检报告格式

```
✅ 编译：go build / go vet 已通过；E2E：按 spec §8 执行并附输出
✅ 变更检查：已完成（列出关键证据）
⚠️ 未决风险：xxx（缓解措施：yyy）
✅ 回滚方案：已验证（环境：test）
```

## 危险信号

| 信号 | 性质 |
|---|---|
| "这个接口很简单，不需要完整字段描述" | 简单接口更容易在执行时产生歧义 |
| "问完了，先按行业标准假设做起来" | 必须等用户回复，不允许基于假设继续 |
| "handler/logic 手动创建更快" | 手动创建的文件下次 goctl 会被覆盖，且格式不对 |
| "这个查询需要单独的 RPC 方法来保持封装" | 如果只为一个 API 做只读聚合，API 层组合已有 RPC 更合适 |
| "Resp 直接写业务字段更简洁" | 项目约定 `{success, data, total?}`（DataResponseBean），缺 Success/Data → 前端拿不到数据 |
| "我推断 spec 没说就用项目默认" | 模糊点必须追问架构师补 spec，不要自己假设 |
| "用户说配过 goctl 模板路径就行，不用 grep" | 反方视角发现的绕开模式 — AI 必须独立 grep + paste 输出（红线 #8） |
