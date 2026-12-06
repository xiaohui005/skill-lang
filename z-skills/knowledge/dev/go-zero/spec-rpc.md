# Go-Zero RPC 规范

## 文件组织

### 目录结构

```
app/rpc/
├── core/                      # 核心业务服务
│   ├── core.proto             # Proto 定义
│   ├── etc/core.yaml          # 配置文件
│   ├── core.go                # 主程序入口
│   ├── internal/
│   │   ├── config/            # 配置结构体
│   │   ├── logic/             # 业务逻辑
│   │   │   ├── user/          # 用户模块（多服务分组）
│   │   │   ├── order/         # 订单模块
│   │   │   └── manager/       # Manager 模式
│   │   ├── server/            # gRPC 服务实现
│   │   └── svc/               # 服务上下文
│   └── client/                # 客户端代码（自动生成）
│
├── wechat/                    # 微信服务
│   ├── wechat.proto
│   └── ...
│
└── job/                       # 异步任务服务
    ├── job.proto
    └── ...
```

### Proto 文件基本结构

```protobuf
syntax = "proto3";

package core;
option go_package = "./core";

// ==================== 通用消息 ====================

message Empty {}

message IdReq {
    int64 id = 1;  // ID
}

message IdResp {
    int64 id = 1;  // ID
}

message SuccessResp {
    bool success = 1;  // 是否成功
}

// ==================== 业务模块 ====================

// 用户相关消息...

// ==================== 服务定义 ====================

service Core {
    // 用户管理
    rpc CreateUser(CreateUserReq) returns (IdResp);
    rpc GetUser(IdReq) returns (UserInfo);
    // ...
}
```

---

## Proto 定义规范

### Message 命名

| 类型 | 规范 | 示例 |
|------|------|------|
| 请求消息 | `{Action}{Entity}Req` | `CreateUserReq`, `ListUserReq` |
| 响应消息 | `{Action}{Entity}Resp` | `CreateUserResp`, `ListUserResp` |
| 信息消息 | `{Entity}Info` | `UserInfo`, `OrderInfo` |
| 枚举消息 | `{Entity}Enum` | `UserEnum`, `StatusEnum` |
| 通用消息 | 描述性名称 | `Empty`, `IdReq`, `IdResp` |

### 字段命名

```protobuf
message UserInfo {
    int64 id = 1;              // 主键ID（小写）
    int64 userId = 2;          // 外键（camelCase）
    string userName = 3;       // 用户名（camelCase）
    string createTime = 4;     // 创建时间（camelCase）
    int64 status = 5;          // 状态
    int64 fansCount = 6;       // 粉丝数
    bool isActive = 7;         // 布尔值
}
```

**关键规则：**
- 使用 `camelCase`（不是 `snake_case`）
- ID 字段：`id`、`userId`、`guildId`
- 时间字段：`createTime`、`updateTime`、`lastSyncAt`
- 状态字段：`status`、`syncStatus`、`authStatus`
- 计数字段：`fansCount`、`totalCount`
- 布尔字段：`isActive`、`isValid`

### 基本类型选择

| 用途 | 类型 | 说明 |
|------|------|------|
| 主键/外键 | `int64` | 统一使用 int64 |
| 状态/枚举 | `int64` | 便于扩展 |
| 金额 | `string` | 避免精度问题，使用 decimal 字符串 |
| 时间 | `string` | ISO 8601 格式 |

### 可空字段处理

新接口优先使用 `optional`，存量接口保持约定值并在注释中写清语义。

```protobuf
message UpdateUserReq {
    int64 id = 1;
    optional string name = 2;    // nil = 不更新
    optional int32 status = 3;   // nil = 不更新，0/1/2 = 显式设置
}
```

```go
if in.Name != nil {
    user.Name = *in.Name
}
if in.Status != nil {
    user.Status = int64(*in.Status)
}
```

### 时间字段

```protobuf
message UserInfo {
    string createTime = 10;   // 格式：2025-01-22 10:30:00
    string updateTime = 11;   // 格式：2025-01-22 10:30:00
    string lastLoginAt = 12;  // 格式：2025-01-22T10:30:00Z（ISO 8601）
}

// 时间范围查询
message ListUserReq {
    string startDate = 5;     // 格式：2025-01-01
    string endDate = 6;       // 格式：2025-01-31
}
```

### 字段编号规范

```protobuf
message UserInfo {
    // 1-10: 基本信息
    int64 id = 1;
    string name = 2;
    string phone = 3;
    string email = 4;
    string avatar = 5;

    // 11-20: 业务信息
    int64 departmentId = 11;
    string departmentName = 12;
    int64 roleId = 13;
    string roleName = 14;
    int64 status = 15;

    // 21-30: 统计信息
    int64 loginCount = 21;
    string lastLoginAt = 22;
    string lastLoginIp = 23;

    // 31-40: 时间戳
    string createTime = 31;
    string updateTime = 32;
}
```

**规则：**
- 按逻辑分组分配编号
- 相关字段编号相近
- 预留空间便于扩展
- 删除字段后编号不复用

---

## Service 定义

```protobuf
service Core {
    // 创建操作：Create{Entity}
    rpc CreateUser(CreateUserReq) returns (IdResp);

    // 获取单个：Get{Entity}
    rpc GetUser(IdReq) returns (UserInfo);

    // 获取列表：List{Entity}
    rpc ListUser(ListUserReq) returns (ListUserResp);

    // 更新操作：Update{Entity}
    rpc UpdateUser(UpdateUserReq) returns (Empty);

    // 删除操作：Delete{Entity}
    rpc DeleteUser(IdReq) returns (Empty);

    // 选项列表：{Entity}SelectList
    rpc UserSelectList(UserSelectListReq) returns (SelectListResp);

    // 同步操作：Sync{Entity}
    rpc SyncUserData(SyncUserDataReq) returns (SyncResp);

    // 批量操作：Batch{Action}{Entity}
    rpc BatchDeleteUser(BatchDeleteUserReq) returns (BatchDeleteResp);
}
```

---

## 通用消息模式

### 基础通用消息

```protobuf
// 空消息
message Empty {}

// ID 请求
message IdReq {
    int64 id = 1;  // ID
}

// ID 响应（创建操作）
message IdResp {
    int64 id = 1;  // ID
}

// 成功响应
message SuccessResp {
    bool success = 1;  // 是否成功
}

// 批量 ID 请求
message IdsReq {
    repeated int64 ids = 1;  // ID 列表
}
```

### 列表查询模式

```protobuf
// 列表请求（通用结构）
message ListUserReq {
    int64 page = 1;           // 页码
    int64 pageSize = 2;       // 每页数量
    string keyword = 3;       // 搜索关键词
    int64 status = 4;         // 状态过滤
    int64 accountId = 5;      // 账户ID（用于权限过滤）
    string orderBy = 6;       // 排序字段
    string orderDir = 7;      // 排序方向：asc/desc
}

// 列表响应
message ListUserResp {
    repeated UserInfo list = 1;  // 数据列表
    int64 total = 2;             // 总数
}
```

### 选项列表模式

```protobuf
// 通用选项
message SelectInfo {
    string label = 1;   // 显示文本
    int64 value = 2;    // 值
}

// 选项列表响应
message SelectListResp {
    repeated SelectInfo list = 1;
    int64 total = 2;
}

// 扩展选项（带额外信息）
message UserEnum {
    int64 value = 1;        // ID
    string label = 2;       // 显示名称
    string phone = 3;       // 手机号
    int64 departmentId = 4; // 部门ID
}
```

### 同步操作模式

```protobuf
// 同步请求
message SyncUserDataReq {
    int64 userId = 1;        // 用户ID
    string startDate = 2;    // 开始日期
    string endDate = 3;      // 结束日期
    int64 syncType = 4;      // 同步类型：1-增量 2-全量
}

// 同步响应
message SyncResp {
    string syncedFrom = 1;   // 实际同步开始日期
    string syncedTo = 2;     // 实际同步结束日期
    int64 count = 3;         // 同步记录数
    bool skipped = 4;        // 是否跳过（已是最新）
    string lastError = 5;    // 错误信息
}
```

### 批量操作模式

```protobuf
// 批量获取请求
message BatchGetUserReq {
    repeated int64 ids = 1;  // ID 列表
}

// 批量获取响应
message BatchGetUserResp {
    map<int64, UserInfo> data = 1;  // key: userId
}

// 批量删除响应
message BatchDeleteResp {
    int64 successCount = 1;          // 成功数量
    int64 failedCount = 2;           // 失败数量
    repeated string errors = 3;      // 错误信息
}
```

---

## 注释规范

字段使用单行尾部注释，模块之间使用 `=` 分隔线划分区块：

```protobuf
// ==================== 通用消息 ====================

message Empty {}
message IdReq { int64 id = 1; }

// ==================== 用户模块 ====================

message UserInfo {
    int64 id = 1;           // 主键ID
    string name = 2;        // 用户名
    int64 status = 3;       // 状态：1-正常 2-禁用 3-锁定
    int64 userType = 4;     // 用户类型：1-管理员 2-普通用户
}

// ==================== 服务定义 ====================

service Core {
    // 用户管理
    rpc CreateUser(CreateUserReq) returns (IdResp);
}
```

---

## 多服务分组

### Proto 定义

```protobuf
syntax = "proto3";
package core;
option go_package = "./core";

// 用户服务
service User {
    rpc CreateUser(CreateUserReq) returns (IdResp);
    rpc GetUser(IdReq) returns (UserInfo);
    rpc ListUser(ListUserReq) returns (ListUserResp);
}

// 订单服务
service Order {
    rpc CreateOrder(CreateOrderReq) returns (IdResp);
    rpc GetOrder(IdReq) returns (OrderInfo);
    rpc ListOrder(ListOrderReq) returns (ListOrderResp);
}

// 权限服务
service Permission {
    rpc CheckPermission(CheckPermissionReq) returns (CheckPermissionResp);
    rpc GetAccountPermissions(IdReq) returns (PermissionListResp);
}
```

> goctl 命令见 SKILL.md 的「goctl 命令速查」。生成时使用 `-m` 参数启用多服务分组。

---

## 版本化 Proto 设计

> 仅在出现**协议破坏性变更**时才版本化。兼容性判断与演进策略见 **dev-architect** 的 api-versioning 资源。

### v1 → v2 升级模式

```protobuf
// V1（现有 proto，保持稳定）
syntax = "proto3";
package hive.core;
option go_package = "./core";

// V2（破坏性变更时，新建 proto 文件，修改 package 和 go_package）
syntax = "proto3";
package hive.core.v2;
option go_package = "./core/v2";
```

**规则**：
- `package` 命名格式：`{domain}.{service}.v2`
- `go_package` 路径须与 v1 不同，避免生成代码冲突
- 旧字段编号必须用 `reserved` 保留，禁止复用
- v1 和 v2 可部署到同一 RPC 进程（多服务分组），也可独立部署
- 共享 Model 层和 Manager 层，差异通过 Logic 层字段转换处理
