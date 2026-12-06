# Go-Zero 编码红线

默认建议；项目 CLAUDE.md / AGENTS.md 与 spec §3 机制清单优先（见 `../../../conventions/habits.md` 规则优先级）。

## 红线表（🔴 硬约束 / 🟡 决策建议 / 🟢 模式参考）

| # | 规则 | 强度 | 违反后果 | 适用场景 |
|---|---|---|---|---|
| 1 | 手动创建 handler / logic / types / model 文件 → **禁止**，必须用 goctl 生成 | 🔴 | 下次 goctl 生成会被覆盖；命名/格式不符项目规范 | 新增 API / RPC / Model |
| 2 | 修改 `*_gen.go` 文件 → **禁止**，应改 .api / .proto 后重新生成 | 🔴 | 改动会被下次生成覆盖；与协议源不一致 | 任何编码涉及生成文件时 |
| 3 | API Logic 中做业务验证 / 数据查询 / 写操作 / 事务 → **禁止**，移到 RPC Logic | 🔴 | 层级混乱，无法跨 API 复用业务规则；事务破坏分层 | 写 API Logic 时（只读数据组装 = 调多个已有 RPC + 格式转换属于 API Logic） |
| 4 | 事务按 `../../../conventions/mechanism-gate.md` 判定：只有 ≥ 2 次写入且中途失败会留下无法自愈的不一致时才加；单语句、日志 / 审计类附带写、互相独立的写不加。spec §3 机制清单已有结论时以清单为准 | 🟡 | 该加不加 → 部分提交；不该加却加 → 无谓的锁持有与复杂度 | 涉及写库时 |
| 5 | `.api` 文件不用指针字段（`*string` / `*bool` / `*int32` / `*int64`）| 🔴 | go-zero 对指针类型支持不稳：validate 不生效 / json 序列化丢值 / nil 解引用 | 写 `.api` 类型定义；可空字段改用空串约定 + 独立 ToggleXxx 接口 |
| 8 | goctl 命令必须显式 `--home $GOCTL_HOME` | 🔴 | 默认 `~/.goctl/<version>/` 模板会让 model 富方法（RowBuilder / FindAll）退化，必返工 | 任何 goctl api / rpc / model 命令 |
| 9 | 修改 proto 字段编号 / 删除字段不保留 `reserved` | 🔴 | 旧客户端反序列化错乱 / 字段编号冲突 | 改已有 .proto 字段 |
| 10 | DDL 任意变更（字段类型 / 增减 / 索引）→ 必须重新跑 goctl model 命令 | 🔴 | model 类型与 DB 不一致，logic 用错类型 → 二次返工 | 改 up.sql / down.sql 后 |
| 11 | 重构 .api / .proto 前先删除旧生成目录（`app/api/internal/types/` / `app/rpc/{service}/internal/`）| 🔴 | 新旧同名 redeclared 编译错误 | 大改 .api / .proto 时；先用 `git status` 确认无手写自定义文件 |
| 12 | API Logic 返回的 Resp 必须显式设置 `Success: true` + `Data` + `Total`（List 类）| 🔴（DataResponseBean）| 零值 `false` 被前端识别为业务错误；前端 `useRequest` 拿不到数据 | 任何 API Logic 返回 |
| 13 | 错误必须用 `errorx` 构造（`NewBizErrorWithCode` / `NewSystemError`）| 🔴 | 裸 `errors.New` / `fmt.Errorf` 无错误码、无 showType；前端无法分级展示 | 任何 return error 处 |
| 14 | HTTP 响应必须通过 `responsex` 包裹（不直接 `w.Write` / 写 JSON）| 🔴 | 响应格式不统一，破坏 DataResponseBean 契约 | Handler / 中间件错误响应 |
| 15 | validatex 校验必须在 Handler 层完成；data_validator（`ValidateFloat64` / `SanitizeString` / `TruncateString`）必须在写 DB 前 | 🔴 | RPC Logic 重复格式校验；脏数据写入 DB | Handler 调 `svcCtx.Validate.ValidateStruct(req)` / Manager / Logic 写入前 |
| 16 | 事务（`TransactCtx`）内禁止远程 RPC / HTTP 调用 | 🔴 | 长事务 + 锁；网络故障导致事务无法收敛 | 写 Manager 事务时 |
| 17 | 事务失败必须 return error，禁止吞错提交（`_ = err`）| 🔴 | 部分提交 / 数据污染 | 任何 TransactCtx 内代码 |
| 18 | 高峰期禁止执行不可逆 DDL（DROP COLUMN / TRUNCATE 等）| 🔴 | 业务中断不可恢复 | 发布 / 维护窗口决策 |
| 19 | high/critical 变更必须提供回滚触发条件 + 步骤 | 🔴 | 故障无法快速恢复 | 大版本 / 数据迁移 / 鉴权变更 |
| 20 | 没有客观检查证据，禁止标记可发布 | 🔴 | 未验证产出物上线 | code-review / tester 通过后才能交付 |
| 21 | 新增 RPC 方法标准：原子、可复用、有明确数据所有权 | 🟡 | 仅为单 API 做只读聚合的 RPC 方法 → RPC 变胖且不可复用 | 新增 .proto rpc 定义前自检 |
| 22 | 多个已有 RPC 能覆盖数据需求 → API 层组合调用，不在 RPC 新增聚合方法 | 🟡 | RPC 层职责膨胀；API 沦为透传 | API 设计阶段 |
| 25 | 需要事务且同一事务被多个 Logic 复用时，才抽 Manager；只在一处使用的事务直接写在 Logic 里 | 🟢 | 过早抽象 | Manager 决策 |

## 详细说明（关键红线）

### 红线 #5：.api 不用指针字段

反例：
```api
UpdateQrcodeTmplReq {
  TmplId  int64   `json:"tmplId,string" validate:"required"`
  Name    *string `json:"name,optional"`     // ❌ 想表达"空 = 不改"
  Enabled *bool   `json:"enabled,optional"`  // ❌
}
```

go-zero 在 validate / json 序列化阶段对指针类型处理逻辑不一致（可能 nil 解引用 / validate 不生效 / 反序列化丢值）。

正确：
```api
UpdateQrcodeTmplReq {
  TmplId int64  `json:"tmplId,string" validate:"required"`
  Name   string `json:"name,optional"`       // ✅ 空串 = 不改
}

// 启停状态分流到独立接口
ToggleQrcodeTmplReq {
  TmplId  int64 `json:"tmplId,string" validate:"required"`
  Enabled bool  `json:"enabled" validate:"required"`
}
```


### 红线 #8：goctl --home 三段式

执行**任何** `goctl api/rpc/model` 命令前**必须**：

1. **grep 项目 `CLAUDE.md` / `AGENTS.md`** 是否声明自有 goctl 模板路径（关键词：`goctl 模板` / `GOCTL_HOME` / `--home` / `goctl/template`）。**必须把 grep 命令和实际输出 paste 到对话**。
2. **找到声明** → 直接用声明的路径（显式 `--home <路径>`）。
3. **没找到声明** → **必须询问用户**：(a) skill 自带模板（`$GOCTL_HOME=./templates/goctl_template`）/ (b) 项目自有模板（请提供绝对路径）。用户回答后**必须**写回项目 CLAUDE.md 钉死。
4. 后续 goctl 命令直接读 CLAUDE.md 钉死路径，不再询问。
5. 使用 (a) skill 自带模板：goctl 生成 handler.go 后必须把 `__MODULE__` 替换为本项目 go.mod 的 module name：

```bash
mod=$(awk '/^module /{print $2}' go.mod)
grep -rl "__MODULE__" <生成目录> | xargs sed -i.bak "s|__MODULE__|${mod}|g"
find <生成目录> -name '*.bak' -delete
```

前置条件：使用 (a) 模板时，项目须有 `internal/responsex` 包提供 `HttpResponse` / `ParamErrorResponse` / `Response`；若项目采用标准 go-zero `httpx` 风格，应选 (b) 项目自有模板或默认模板。


### 红线 #11：维护 / fork goctl 模板的"三步深度核查"

仅看字节大小不够：

**步骤 1 — 文件清单 + 字节大小对比（粗筛）**：
- `goctl template init --home /tmp/goctl-default` 拿当前版本默认模板
- 对每个同名 `.tpl` 文件做 `diff /tmp/goctl-default/<f> $GOCTL_HOME/<f>`
- 三类分类：「自定义模板缺文件」（补上）/「自定义模板 < default」（高嫌疑漂移）/「自定义模板 ≥ default」（**不要止步于"故意扩展"，进步骤 2/3**）

**步骤 2 — token 级对比**：
- 提取 default 每个文件中的 `{{.xxx}}` 简单变量：`grep -oE '\{\{\.[A-Za-z_][A-Za-z0-9_]*\}\}' default/<f> | sort -u`
- 检查自定义模板同名文件是否每个都含；缺的 → 真实漏洞

**步骤 3 — 全模板语法 + 改写性质核查**：
- 扩展提取所有 `{{...}}` 表达式（含 `{{if}}` / `{{range}}` / `{{end}}` / `{{-}}` 空白控制）
- 缺的逐项判断：等价写法（不算漏）/ 故意改写（如 `httpx.OkJsonCtx` → `responsex.HttpResponse`，确认实现等效）/ 真实漏洞（必须修）

**特别检查清单（高频陷阱）**：
- **customized 配对**：`model/customized.tpl`（0 字节 marker）+ `model/model-gen.tpl` 含 `{{.customized}}` 渲染点 — **两者必须配对**（缺 marker 整个 model 目录 fallback default；缺渲染点即使补 marker 自定义也形同虚设）。lint L11 已自动校验。
- **doc 渲染**：`api/logic.tpl` 用 `{{if .hasDoc}}{{.doc}}{{end}}`（小写）；`api/handler.tpl` 用 `{{if .HasDoc}}{{.Doc}}{{end}}`（大写）— goctl 内部命名不一致，必须严格按 default 写法照搬。
- **K8s API 漂移**：`kube/deployment.tpl` 的 HPA `apiVersion` 容易停留在旧版（`autoscaling/v2beta2` 在 K8s 1.26 已移除），跟进 default 升级。

### 红线 #12：DataResponseBean 响应契约

`responsex.HttpResponse` 在 `err == nil` 时**直接序列化 Resp 不做包装** — `.api` 中 Resp 字段定义 = 前端收到的 JSON 结构。

前端 `@umijs/max` useRequest 依赖 `{success, data, total?}` 剥 `data` 字段。**Resp 缺 `Success` 或 `Data` → 前端拿到 `data: undefined`，页面"搜不到数据"**。

规则：
1. 所有 List/Get 类 Resp 必须含 `Success bool` + `Data <payload>`；List 类额外必须含 `Total int64`。
2. 操作类 Resp（Create/Update/Delete）至少含 `Success bool`，Create 通常附 `Data int64`（新 ID）。
3. API Logic 返回时**显式**设置 `Success: true, Data: ..., Total: ...`，不依赖零值。

> 优先复用 `common.api` 中的 `SuccessResp` / `IdResp` / `SelectListResp` 等通用类型。
