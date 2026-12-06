# Go-Zero API 规范

## 文件组织

### 目录结构

```
app/api/desc/
├── api.api              # 主入口文件（import 所有模块）
├── common.api           # 通用类型定义
├── user.api             # 用户模块
├── order.api            # 订单模块
├── system/              # 系统管理（子目录）
│   ├── account.api
│   ├── role.api
│   └── permission.api
└── wechat/              # 微信模块（子目录）
    ├── authorizer.api
    └── draft.api
```

### 主入口文件（api.api）

```api
syntax = "v1"

info (
    title:   "服务名称"
    desc:    "服务描述"
    author:  "作者"
    version: "v1"
)

// 导入通用模块
import "common.api"

// 导入业务模块
import "user.api"
import "order.api"

// 导入子目录模块
import "system/account.api"
import "system/role.api"
import "wechat/authorizer.api"
```

### 通用类型文件（common.api）

```api
syntax = "v1"

type (
    // 空请求/响应
    Empty {}

    // ID 请求
    IdReq {
        Id int64 `json:"id" validate:"required" label:"ID"`
    }

    // 成功响应
    SuccessResp {
        Success bool `json:"success"`
    }

    // ID 响应（创建操作）
    IdResp {
        Success bool  `json:"success"`
        Data    int64 `json:"data"`
    }

    // 下拉选项
    SelectOption {
        Value int64  `json:"value"`
        Label string `json:"label"`
    }

    // 下拉列表响应
    SelectListResp {
        Success bool           `json:"success"`
        Data    []SelectOption `json:"data"`
    }
)
```

---

## 路由定义规范

### HTTP 方法选择

遵循 RESTful 语义，URL 以**复数名词**表示资源，HTTP 方法表示操作：

| 操作 | 方法 | 路由模式 | 示例 |
|------|------|---------|------|
| 创建 | POST | `post /{resources}` | `post /users` |
| 获取详情 | GET | `get /{resources}/:id` | `get /users/:id` |
| 更新 | PUT | `put /{resources}/:id` | `put /users/:id` |
| 删除 | DELETE | `delete /{resources}/:id` | `delete /users/:id` |
| 列表查询 | GET | `get /{resources}` | `get /users` |
| 选项列表 | GET | `get /{resources}/options` | `get /users/options` |
| 批量操作 | POST | `post /{resources}/batch-{action}` | `post /users/batch-delete` |
| 子资源 | 嵌套 | `get /{parent}/:id/{child}` | `get /users/:id/orders` |

### 路由命名规范

| 规则 | 正确 | 错误 |
|------|------|------|
| 资源用复数名词 | `/users` | `/user`、`/getUser` |
| 多单词用 kebab-case | `/user-profiles` | `/userProfiles`、`/user_profiles` |
| URL 不含动词 | `POST /users` | `POST /users/create` |
| 路径参数用 `:id` | `/users/:id` | `/users/{id}` |

### 参数传递约定

| HTTP 方法 | 参数位置 | Tag |
|-----------|---------|-----|
| GET | path 参数 + query 参数 | `path:"id"` / `form:"keyword"` |
| POST / PUT | path 参数 + JSON Body | `path:"id"` / `json:"name"` |
| DELETE | path 参数 | `path:"id"` |

### 路由定义示例

```api
@server (
    jwt:    JwtAuth
    prefix: /api/v1
    group:  user
)
service api {
    @doc "创建用户"
    @handler CreateUser
    post /users (CreateUserReq) returns (CreateUserResp)

    @doc "获取用户详情"
    @handler GetUser
    get /users/:id (GetUserReq) returns (GetUserResp)

    @doc "更新用户"
    @handler UpdateUser
    put /users/:id (UpdateUserReq) returns (UpdateUserResp)

    @doc "删除用户"
    @handler DeleteUser
    delete /users/:id (DeleteUserReq) returns (DeleteUserResp)

    @doc "用户列表"
    @handler ListUser
    get /users (ListUserReq) returns (ListUserResp)

    @doc "用户选项列表"
    @handler UserSelectList
    get /users/options (UserSelectListReq) returns (UserSelectListResp)
}
```

---

## @server 注解详解

### 完整参数

```api
@server (
    jwt:        JwtAuth              // JWT 认证标识（对应配置文件中的 JwtAuth）
    prefix:     /api/v1              // URL 前缀
    group:      user                 // 分组目录（生成 handler/user/, logic/user/）
    middleware: AuthMiddleware,PermMiddleware  // 中间件（多个用逗号分隔）
    timeout:    30s                  // 请求超时时间
    maxBytes:   10485760             // 最大请求体大小（10MB）
)
```

### 分组策略

#### 按模块分组

```api
// 用户模块
@server (
    jwt:    JwtAuth
    prefix: /api/v1
    group:  user
)
service api {
    @handler CreateUser
    post /users (CreateUserReq) returns (CreateUserResp)

    @handler GetUser
    get /users/:id (GetUserReq) returns (GetUserResp)
}

// 订单模块
@server (
    jwt:    JwtAuth
    prefix: /api/v1
    group:  order
)
service api {
    @handler CreateOrder
    post /orders (CreateOrderReq) returns (CreateOrderResp)

    @handler ListOrder
    get /orders (ListOrderReq) returns (ListOrderResp)
}
```

#### 按子模块分组

```api
// 资产-手机设备
@server (
    jwt:    JwtAuth
    prefix: /api/v1
    group:  asset/mobile
)
service api {
    @handler CreateMobileDevice
    post /assets/mobiles (CreateMobileDeviceReq) returns (IdResp)

    @handler ListMobileDevice
    get /assets/mobiles (ListMobileDeviceReq) returns (ListMobileDeviceResp)
}

// 资产-抖音号
@server (
    jwt:    JwtAuth
    prefix: /api/v1
    group:  asset/douyin
)
service api {
    @handler CreateDouyinAsset
    post /assets/douyins (CreateDouyinAssetReq) returns (IdResp)
}
```

#### 公开接口（无 JWT）

```api
// 登录注册等公开接口（非资源型操作，使用动词路径）
@server (
    prefix: /api/v1
    group:  auth
)
service api {
    @doc "用户登录"
    @handler Login
    post /auth/login (LoginReq) returns (LoginResp)

    @doc "用户注册"
    @handler Register
    post /auth/register (RegisterReq) returns (RegisterResp)
}
```

## 中间件开发

### 签名

go-zero 中间件统一签名为 `func(next http.HandlerFunc) http.HandlerFunc`。结构体式中间件通过 `Handle` 方法返回该签名。

### 开发步骤

1. **创建文件**：在 `app/api/internal/middleware/` 下新建中间件文件
2. **ServiceContext 注册**：在 `svc/service_context.go` 中实例化并赋值到 `ServiceContext` 字段
3. **.api 文件声明**：在 `@server` 注解中添加 `middleware: XxxMiddleware`
4. **重新生成**：执行 `goctl api go` 重新生成（goctl 会自动关联中间件到路由）

### 结构体式中间件（需要依赖注入）

```go
// middleware/auth_middleware.go
type AuthMiddleware struct{}

func NewAuthMiddleware() *AuthMiddleware {
    return &AuthMiddleware{}
}

func (m *AuthMiddleware) Handle(next http.HandlerFunc) http.HandlerFunc {
    return func(w http.ResponseWriter, r *http.Request) {
        tenantId := jwtx.GetTenantIdFromCtx(r.Context())
        if tenantId == 0 {
            httpx.ErrorCtx(r.Context(), w, fmt.Errorf("unauthorized"))
            return
        }
        next(w, r)
    }
}
```

### 函数式中间件（无状态/闭包）

```go
// middleware/ratelimit.go — 基于 session_id 的滑动窗口限流
func NewRateLimitMiddleware(rds *redis.Redis, rate int, window int) rest.Middleware {
    return func(next http.HandlerFunc) http.HandlerFunc {
        return func(w http.ResponseWriter, r *http.Request) {
            key := "rate:" + r.Header.Get("X-Session-Id")
            // 滑动窗口限流逻辑...
            if exceeded {
                responsex.ParamErrorResponse(r, w, errorx.NewRequestParamError("请求过于频繁"))
                return
            }
            next(w, r)
        }
    }
}
```

### 注意事项

- 中间件只做**横切关注点**（鉴权、限流、日志、CORS），不做业务逻辑
- 错误响应统一走 `responsex` 或 `httpx.ErrorCtx`，不要直接 `w.Write`
- 多个中间件按 `@server` 中声明顺序依次执行
- `goctl` 生成的中间件骨架文件不要删除，在其基础上填充逻辑

---

## 类型定义规范

### 请求类型命名

| 操作 | 命名规范 | 示例 |
|------|----------|------|
| 创建 | `Create{Entity}Req` | `CreateUserReq` |
| 获取 | `Get{Entity}Req` | `GetUserReq` |
| 更新 | `Update{Entity}Req` | `UpdateUserReq` |
| 删除 | `Delete{Entity}Req` | `DeleteUserReq` |
| 列表 | `List{Entity}Req` | `ListUserReq` |
| 选项 | `{Entity}SelectListReq` | `UserSelectListReq` |

### 响应类型命名

| 操作 | 命名规范 | 示例 |
|------|----------|------|
| 创建 | `Create{Entity}Resp` | `CreateUserResp` |
| 获取 | `Get{Entity}Resp` | `GetUserResp` |
| 更新 | `Update{Entity}Resp` | `UpdateUserResp` |
| 删除 | `Delete{Entity}Resp` | `DeleteUserResp` |
| 列表 | `List{Entity}Resp` | `ListUserResp` |
| 信息 | `{Entity}Info` | `UserInfo` |

### 字段 Tag 详解

#### json Tag（Body 参数）

```api
type CreateUserReq {
    // 必填字段
    Name string `json:"name"`

    // 可选字段（空值不报错）
    Remark string `json:"remark,optional"`

    // 可选 + 忽略空值
    Avatar string `json:"avatar,optional,omitempty"`
}
```

#### form Tag（Query 参数）

```api
type ListUserReq {
    // 必填 + 默认值
    Page     int64 `form:"page,default=1"`
    PageSize int64 `form:"page_size,default=20"`

    // 可选参数
    Keyword string `form:"keyword,optional"`
    Status  int64  `form:"status,optional"`

    // 范围参数
    StartDate string `form:"start_date,optional"`
    EndDate   string `form:"end_date,optional"`
}
```

#### path Tag（路径参数）

```api
type GetUserReq {
    Id int64 `path:"id"`
}

// 路由定义
// get /users/:id (GetUserReq) returns (GetUserResp)
```

#### header Tag（请求头）

```api
type UploadReq {
    ContentType string `header:"Content-Type"`
    Token       string `header:"Authorization,optional"`
}
```

### 验证规则详解

> **前提**：`validate` tag 不由 go-zero 自动执行，需在 `@server(middleware: ...)` 中注册 `validatex` 中间件后才生效。未注册时 validate tag 仅作为文档注释，不产生运行时错误。

#### 必填验证

```api
// 必填
Name string `json:"name" validate:"required" label:"姓名"`

// 必填 + 非空字符串
Name string `json:"name" validate:"required,ne=" label:"姓名"`
```

#### 长度验证

```api
// 精确长度
Phone string `json:"phone" validate:"required,len=11" label:"手机号"`

// 长度范围
Name string `json:"name" validate:"required,min=2,max=50" label:"姓名"`

// 最小长度
Password string `json:"password" validate:"required,min=6" label:"密码"`
```

#### 数值验证

```api
// 范围
Age int64 `json:"age" validate:"min=0,max=150" label:"年龄"`

// 大于/小于
Score int64 `json:"score" validate:"gt=0,lt=100" label:"分数"`

// 大于等于/小于等于
Count int64 `json:"count" validate:"gte=1,lte=1000" label:"数量"`
```

#### 枚举验证

```api
// 数值枚举
Status int64 `json:"status" validate:"oneof=1 2 3" label:"状态"`

// 字符串枚举
Gender string `json:"gender" validate:"oneof=male female" label:"性别"`

// 可选枚举
Type int64 `json:"type,optional" validate:"omitempty,oneof=1 2 3" label:"类型"`
```

#### 格式验证

```api
// 邮箱
Email string `json:"email" validate:"required,email" label:"邮箱"`

// URL
Website string `json:"website" validate:"omitempty,url" label:"网站"`

// UUID
TraceId string `json:"trace_id" validate:"omitempty,uuid" label:"追踪ID"`

// 日期时间（需自定义）
Date string `json:"date" validate:"omitempty,datetime=2006-01-02" label:"日期"`
```

---

## 响应结构规范

### 强制约定（DataResponseBean）

`responsex.HttpResponse` 在 `err == nil` 时**直接序列化 Resp 不做包装**（只有错误分支才走 `MsgResponseBean` 包装）——**`.api` 中 Resp 的字段定义 = 前端收到的 JSON 结构**。

前端 `@umijs/max` useRequest 依赖 `DataResponseBean` 结构（`{success, data, total?}`）剥 `data` 字段。**Resp 缺 `Success` 或 `Data` → 前端拿到 `data: undefined`，页面直接"搜不到数据"**。

规则：

1. **所有 List/Get 类 Resp 必须含 `Success bool` + `Data <payload>`**；List 类额外必须含 `Total int64`。
2. **操作类 Resp**（Create/Update/Delete）至少含 `Success bool`，Create 通常附 `Data int64`（新 ID）。
3. **API Logic 返回时显式设置** `Success: true, Data: ..., Total: ...`，**不要依赖零值**（零值 `false` 会被前端识别为业务错误）。

> 违反此约定是 code-reviewer 的 Major 级别问题。新增 Resp 前，优先复用 `common.api` 中的 `SuccessResp` / `IdResp` / `SelectListResp` 等通用类型。

---

### 创建操作

```api
type CreateUserResp {
    Success bool  `json:"success"`
    Data    int64 `json:"data"`  // 返回新建记录的 ID
}
```

### 获取详情

```api
type GetUserResp {
    Success bool     `json:"success"`
    Data    UserInfo `json:"data"`
}

type UserInfo {
    Id        int64  `json:"id"`
    Name      string `json:"name"`
    Phone     string `json:"phone"`
    Status    int64  `json:"status"`
    CreatedAt string `json:"created_at"`
    UpdatedAt string `json:"updated_at"`
}
```

### 更新/删除操作

```api
type UpdateUserResp {
    Success bool   `json:"success"`
    Msg     string `json:"msg,optional"`  // 操作结果提示
}

type DeleteUserResp {
    Success bool   `json:"success"`
    Msg     string `json:"msg,optional"`  // 操作结果提示
}
```

### 列表查询

```api
type ListUserResp {
    Success bool       `json:"success"`
    Data    []UserInfo `json:"data"`   // 注意：用 Data 不是 List
    Total   int64      `json:"total"`
}
```

### 选项列表

```api
type UserSelectOption {
    Value int64  `json:"value"`  // ID
    Label string `json:"label"`  // 显示文本
}

type UserSelectListResp {
    Success bool               `json:"success"`
    Data    []UserSelectOption `json:"data"`
}
```

### 批量操作

```api
type BatchDeleteResp {
    Success      bool     `json:"success"`
    SuccessCount int64    `json:"success_count"`
    FailedCount  int64    `json:"failed_count"`
    Errors       []string `json:"errors,optional"`
}
```

---

## OpenAPI 文档

### 响应格式

后端使用 `responsex.HttpResponse` 统一包裹响应，实际返回格式：

```json
// 成功响应
{"success": true, "data": {"id": 123, "name": "张三"}}

// 列表响应
{"success": true, "data": [...], "total": 100}

// 业务错误
{"success": false, "msg": "手机号已存在", "showType": 1}

// 系统错误
{"success": false, "msg": "服务器内部错误", "showType": 2}
```

**showType 错误展示方式**：

| 值 | 含义 | 前端行为 |
|----|------|---------|
| 0 | silent | 静默处理，不展示 |
| 1 | message.warn | 警告提示（轻量） |
| 2 | message.error | 错误提示（醒目） |
| 4 | notification | 通知栏提示（右上角） |
| 9 | page | 跳转错误页 |

### 输出路径约定

后端 OpenAPI 统一导出到 `docs/backend-api/` 目录，文件名对应 API 入口名：

| 场景 | 后端生成位置 | 说明 |
|------|------------|------|
| 单入口 | `docs/backend-api/admin-api.json` | 只有一个 API 入口时 |
| 多入口 | `docs/backend-api/admin-api.json` + `docs/backend-api/app-api.json` | 每个入口独立导出 |
| 前端使用 | `client/web/docs/openapi.json`（或按需软链） | 前端从此路径读取 |

生成后需将文件复制或软链到前端项目的 `docs/` 目录。OpenAPI 文档中的 response schema 需要反映 `responsex` 的包裹层。

> goctl 命令见 SKILL.md 的「goctl 命令速查」。

---

## 版本化 API 设计

> 仅在出现**破坏性变更**且调用方无法同步升级时才创建新版本。兼容性判断与演进策略见 dev-architect 的 api-versioning 资源。

### v1 → v2 升级模式

v1 和 v2 共享同一个 API 进程，通过不同 `prefix` 区分路由，通过不同 `group` 生成到独立的 handler/logic 目录，共享 RPC 层（业务逻辑不重复写）。

```api
// 原版本保持不变
@server(
    jwt:    JwtAuth
    prefix: /api/v1
    group:  user
)
service api {
    @handler GetUser
    get /users/:id (GetUserReq) returns (GetUserResp)
}

// 破坏性变更时新建 v2（新的类型定义 + 新的 group，prefix 改为 v2）
@server(
    jwt:    JwtAuth
    prefix: /api/v2
    group:  user/v2         // 生成到 handler/user/v2、logic/user/v2 独立目录
)
service api {
    @handler GetUser
    get /users/:id (GetUserReqV2) returns (GetUserRespV2)
}
```

**规则**：
- `v1` 保持稳定，不修改已有 handler/logic
- `v2` 的 `group` 加 `/v2` 后缀，生成到独立目录，避免覆盖 v1 文件
- 两个版本共用同一个 RPC service，差异通过字段转换处理

---

## 反面例子：指针字段在 go-zero 框架的坑

**症状**：用 `*string` / `*bool` / `*int32` 等指针类型表达"可空"，validate 或 json 序列化阶段出现异常 / 行为不一致。

**错误用法**（go-zero 对指针类型支持不稳）：

```
❌
UpdateQrcodeTmplReq {
  TmplId  int64   `json:"tmplId,string" validate:"required"`
  Name    *string `json:"name,optional"`     // 想表达"空 = 不改"
  Enabled *bool   `json:"enabled,optional"`  // 想表达"空 = 不改"
}
```

**根因**：go-zero 在 validate / json 序列化阶段对指针类型处理逻辑不一致（可能导致 nil 指针解引用 / validate tag 不生效 / 反序列化丢值）。

**正确用法 1**（拆分语义 + 用空串约定）：

```
✅
UpdateQrcodeTmplReq {
  TmplId int64  `json:"tmplId,string" validate:"required"`
  Name   string `json:"name,optional"`       // 空串 = 不改
}

ToggleQrcodeTmplReq {
  TmplId  int64 `json:"tmplId,string" validate:"required"`
  Enabled bool  `json:"enabled" validate:"required"`
}
```

**正确用法 2**（如果业务真的需要"未传 vs 传空串"区分，用包装字段显式建模）：

```
✅
UpdateUserReq {
  UserId       int64  `json:"userId,string" validate:"required"`
  HasName      bool   `json:"hasName"`              // 显式标记是否更新
  Name         string `json:"name,optional"`         // 当 HasName=true 时生效
  HasNickname  bool   `json:"hasNickname"`
  Nickname     string `json:"nickname,optional"`
}
```

**通用原则**：
- 简单 update → string 空串约定 / 单独 ToggleXxx 接口
- 复杂部分更新场景 → HasXxx + Xxx 双字段显式建模

