# Logic 层规范

## 分层职责

```mermaid
flowchart TD
    A[API Logic — 薄层：types ↔ proto 转换] -->|RPC 调用| B[RPC Logic — 核心：业务逻辑]
    B --> C[Manager — 可选：事务/跨 Model]
    B --> D[Model — 数据访问]
    C --> D
```

| 层级 | 职责 | 包含 | 不包含 |
|------|------|------|--------|
| **API Logic** | 参数转换 | types → proto 转换 | 业务逻辑 |
| **RPC Logic** | 业务逻辑 | 验证、查询、操作 | 复杂流程 |
| **Manager** | 复杂业务 | 事务、跨 Model | 简单 CRUD |

---

## CRUD 模式

> 标准 CRUD 的编码步骤约定。API Logic 仅做转换，RPC Logic 承载业务。

### RPC Logic — Create

```go
func (l *CreateUserLogic) CreateUser(in *core.CreateUserReq) (*core.IdResp, error) {
    // 1. 参数验证
    if in.Name == "" {
        return nil, errorx.NewRequestParamError("姓名不能为空")
    }

    // 2. 唯一性检查
    existing, err := l.svcCtx.UserModel.FindByPhone(l.ctx, in.Phone)
    if err != nil && err != model.ErrNotFound {
        return nil, err
    }
    if existing != nil {
        return nil, errors.Wrapf(
            errorx.NewBizErrorWithCode(errorx.DataAlreadyExistsError, "手机号已存在"),
            "phone: %s", in.Phone)
    }

    // 3. 关联数据检查（检查存在性 + 状态）
    if in.DepartmentId > 0 {
        dept, err := l.svcCtx.DepartmentModel.FindOne(l.ctx, in.DepartmentId)
        if err == model.ErrNotFound {
            return nil, errors.Wrapf(
                errorx.NewBizErrorWithCode(errorx.DataNotFoundError, "部门不存在"),
                "department_id: %d", in.DepartmentId)
        }
        if err != nil {
            return nil, err
        }
    }

    // 4. 设置默认值
    status := in.Status
    if status == 0 {
        status = 1
    }

    // 5. 插入数据
    result, err := l.svcCtx.UserModel.Insert(l.ctx, &model.User{
        Name:         in.Name,
        Phone:        in.Phone,
        DepartmentId: in.DepartmentId,
        Status:       status,
    })
    if err != nil {
        return nil, err
    }

    id, _ := result.LastInsertId()

    // 6. 记录日志
    logx.WithContext(l.ctx).Infow("创建用户成功",
        logx.Field("user_id", id),
        logx.Field("name", in.Name),
    )

    return &core.IdResp{Id: id}, nil
}
```

### RPC Logic — Get

```go
func (l *GetUserLogic) GetUser(in *core.IdReq) (*core.UserInfo, error) {
    // 1. 查询数据
    user, err := l.svcCtx.UserModel.FindOne(l.ctx, in.Id)
    if err == model.ErrNotFound {
        return nil, errors.Wrapf(
            errorx.NewBizErrorWithCode(errorx.DataNotFoundError, "用户不存在"),
            "user_id: %d", in.Id)
    }
    if err != nil {
        return nil, err
    }

    // 2. 关联数据查询（可选）
    var departmentName string
    if user.DepartmentId > 0 {
        dept, err := l.svcCtx.DepartmentModel.FindOne(l.ctx, user.DepartmentId)
        if err == nil {
            departmentName = dept.Name
        }
    }

    // 3. 数据转换
    return &core.UserInfo{
        Id:             user.Id,
        Name:           user.Name,
        Phone:          user.Phone,
        DepartmentName: departmentName,
        Status:         user.Status,
        CreateTime:     user.CreatedAt.Format("2006-01-02 15:04:05"),
    }, nil
}
```

### RPC Logic — Update

```go
func (l *UpdateUserLogic) UpdateUser(in *core.UpdateUserReq) (*core.Empty, error) {
    // 1. 查询原数据
    user, err := l.svcCtx.UserModel.FindOne(l.ctx, in.Id)
    if err == model.ErrNotFound {
        return nil, errors.Wrapf(
            errorx.NewBizErrorWithCode(errorx.DataNotFoundError, "用户不存在"),
            "user_id: %d", in.Id)
    }
    if err != nil {
        return nil, err
    }

    // 2. 唯一性检查（修改了唯一字段时）
    if in.Phone != "" && in.Phone != user.Phone {
        existing, err := l.svcCtx.UserModel.FindByPhone(l.ctx, in.Phone)
        if err != nil && err != model.ErrNotFound {
            return nil, err
        }
        if existing != nil {
            return nil, errors.Wrapf(
                errorx.NewBizErrorWithCode(errorx.DataAlreadyExistsError, "手机号已存在"),
                "phone: %s", in.Phone)
        }
    }

    // 3. 更新字段（只更新非空字段）
    if in.Name != "" {
        user.Name = in.Name
    }
    if in.Phone != "" {
        user.Phone = in.Phone
    }
    if in.DepartmentId > 0 {
        user.DepartmentId = in.DepartmentId
    }
    if in.Status > 0 {
        user.Status = in.Status
    }

    // 4. 执行更新
    err = l.svcCtx.UserModel.Update(l.ctx, user)
    if err != nil {
        return nil, err
    }

    logx.WithContext(l.ctx).Infow("更新用户成功", logx.Field("user_id", in.Id))
    return &core.Empty{}, nil
}
```

### RPC Logic — Delete

```go
func (l *DeleteUserLogic) DeleteUser(in *core.IdReq) (*core.Empty, error) {
    // 1. 查询数据
    user, err := l.svcCtx.UserModel.FindOne(l.ctx, in.Id)
    if err == model.ErrNotFound {
        return nil, errors.Wrapf(
            errorx.NewBizErrorWithCode(errorx.DataNotFoundError, "用户不存在"),
            "user_id: %d", in.Id)
    }
    if err != nil {
        return nil, err
    }

    // 2. 业务规则检查
    if user.Status == 1 {
        return nil, errorx.NewBizErrorWithCode(errorx.DataDisabledError, "正常状态用户无法删除")
    }

    // 3. 关联数据检查
    hasOrders, err := l.checkUserHasOrders(in.Id)
    if err != nil {
        return nil, err
    }
    if hasOrders {
        return nil, errorx.NewBizErrorWithCode(errorx.DataHasRefError, "用户存在关联订单")
    }

    // 4. 执行删除（软删除）
    err = l.svcCtx.UserModel.SoftDelete(l.ctx, in.Id)
    if err != nil {
        return nil, err
    }

    logx.WithContext(l.ctx).Infow("删除用户成功", logx.Field("user_id", in.Id))
    return &core.Empty{}, nil
}
```

### RPC Logic — List

```go
func (l *ListUserLogic) ListUser(in *core.ListUserReq) (*core.ListUserResp, error) {
    // 1. 参数校验
    if in.Page < 1 {
        in.Page = 1
    }
    if in.PageSize < 1 || in.PageSize > 100 {
        in.PageSize = 20
    }

    // 2. 构建查询条件
    whereBuilder := squirrel.And{
        squirrel.Eq{"deleted_at": nil},
    }

    if in.Status > 0 {
        whereBuilder = append(whereBuilder, squirrel.Eq{"status": in.Status})
    }
    if in.DepartmentId > 0 {
        whereBuilder = append(whereBuilder, squirrel.Eq{"department_id": in.DepartmentId})
    }
    if in.Keyword != "" {
        whereBuilder = append(whereBuilder, squirrel.Or{
            squirrel.Like{"name": "%" + in.Keyword + "%"},
            squirrel.Like{"phone": "%" + in.Keyword + "%"},
        })
    }

    // 3. 查询列表
    list, total, err := l.svcCtx.UserModel.FindList(l.ctx, in.Page, in.PageSize, whereBuilder)
    if err != nil {
        return nil, err
    }

    // 4. 数据转换
    userList := make([]*core.UserInfo, 0, len(list))
    for _, user := range list {
        userList = append(userList, &core.UserInfo{
            Id:         user.Id,
            Name:       user.Name,
            Phone:      user.Phone,
            Status:     user.Status,
            CreateTime: user.CreatedAt.Format("2006-01-02 15:04:05"),
        })
    }

    return &core.ListUserResp{
        List:  userList,
        Total: total,
    }, nil
}
```

### API Logic（薄层模板）

```go
// API Logic 仅做数据转换，不包含业务逻辑
func (l *CreateUserLogic) CreateUser(req *types.CreateUserReq) (*types.CreateUserResp, error) {
    // 1. 类型转换：types → proto
    result, err := l.svcCtx.CoreRpc.CreateUser(l.ctx, &core.CreateUserReq{
        Name:         req.Name,
        Phone:        req.Phone,
        DepartmentId: req.DepartmentId,
    })
    if err != nil {
        return nil, err  // 错误直接透传
    }

    // 2. 类型转换：proto → types
    return &types.CreateUserResp{
        Success: true,
        Data:    result.Id,
    }, nil
}
```

### CRUD 测试联动（必须）

每个新增/修改的 CRUD Logic 都必须补对应测试，至少覆盖：正常路径、参数错误、数据不存在/状态冲突、下游依赖失败。

---

## Manager 模式

### 何时使用 Manager

| 场景 | 使用 Manager |
|------|-------------|
| 简单 CRUD / 单处使用的逻辑 | 否，直接写在 Logic |
| 跨多个 Model 读取但不需要原子性 | 否 |
| 需要事务（按 mechanism-gate 判定）且被 ≥ 2 个 Logic 复用 | 是 |
| 同一复杂流程在 ≥ 3 处重复 | 是 |

### Manager 目录结构

```
internal/logic/
├── user/
│   ├── createuserlogic.go
│   └── manager/
│       └── usermanager.go
```

### 基础 Manager

```go
// internal/logic/user/manager/usermanager.go
type UserManager struct {
    ctx    context.Context
    svcCtx *svc.ServiceContext
}

func NewUserManager(ctx context.Context, svcCtx *svc.ServiceContext) *UserManager {
    return &UserManager{ctx: ctx, svcCtx: svcCtx}
}
```

### 事务 Manager

```go
func (m *OrderManager) CreateOrderWithTransaction(req *CreateOrderReq) (int64, error) {
    var orderId int64

    err := m.svcCtx.DB.TransactCtx(m.ctx, func(ctx context.Context, session sqlx.Session) error {
        // 1. 检查库存
        product, err := m.svcCtx.ProductModel.FindOne(ctx, req.ProductId)
        if err != nil {
            return err
        }
        if product.Stock < req.Quantity {
            return errorx.NewBizErrorWithCode(errorx.BizCommonError, "库存不足")
        }

        // 2. 扣减库存
        _, err = session.ExecCtx(ctx,
            "UPDATE products SET stock = stock - ? WHERE id = ? AND stock >= ?",
            req.Quantity, req.ProductId, req.Quantity)
        if err != nil {
            return err
        }

        // 3. 创建订单
        result, err := session.ExecCtx(ctx,
            "INSERT INTO orders (user_id, product_id, quantity, amount) VALUES (?, ?, ?, ?)",
            req.UserId, req.ProductId, req.Quantity, req.Amount)
        if err != nil {
            return err
        }

        orderId, _ = result.LastInsertId()
        return nil
    })

    if err != nil {
        return 0, err
    }

    return orderId, nil
}
```

### 在 Logic 中使用 Manager

```go
func (l *CreateOrderLogic) CreateOrder(in *core.CreateOrderReq) (*core.IdResp, error) {
    manager := manager.NewOrderManager(l.ctx, l.svcCtx)
    orderId, err := manager.CreateOrderWithTransaction(&manager.CreateOrderReq{
        UserId:    in.UserId,
        ProductId: in.ProductId,
        Quantity:  in.Quantity,
        Amount:    in.Amount,
    })
    if err != nil {
        return nil, err
    }

    return &core.IdResp{Id: orderId}, nil
}
```

---

## 枚举规范

Go 没有原生 enum，统一使用以下模式避免零值歧义：

```go
// 从 1 开始，避免零值与未设置混淆
type Status int64
const (
    StatusPending Status = iota + 1
    StatusActive
    StatusDisabled
)

var StatusNames = map[Status]string{
    StatusPending:  "待处理",
    StatusActive:   "已激活",
    StatusDisabled: "已禁用",
}

func IsValidStatus(s Status) bool {
    _, ok := StatusNames[s]
    return ok
}
```

**验证时机**：Create/Update 必须验证（写入非法值会污染数据），List/Get/Delete 无需验证。

**筛选逻辑**：`if in.Status > 0 { builder.Where("status = ?", in.Status) }`（零值表示不筛选）

---

## 接口实现模式

> 以下模式适用于 RPC Logic 层，是批量/分页/幂等等高频场景的标准实现，直接参考编写。

### 批量接口设计

#### 批量获取

```go
func (l *BatchGetUserLogic) BatchGetUser(in *core.BatchGetUserReq) (*core.BatchGetUserResp, error) {
    if len(in.Ids) == 0 {
        return &core.BatchGetUserResp{Users: make(map[int64]*core.UserInfo)}, nil
    }
    if len(in.Ids) > 100 {
        return nil, errorx.NewRequestParamError("单次最多查询 100 条")
    }
    // 去重
    idSet := make(map[int64]bool)
    uniqueIds := make([]int64, 0, len(in.Ids))
    for _, id := range in.Ids {
        if !idSet[id] {
            idSet[id] = true
            uniqueIds = append(uniqueIds, id)
        }
    }
    users, err := l.svcCtx.UserModel.FindByIds(l.ctx, uniqueIds)
    if err != nil {
        return nil, err
    }
    result := make(map[int64]*core.UserInfo)
    for _, user := range users {
        result[user.Id] = &core.UserInfo{Id: user.Id, Name: user.Name}
    }
    return &core.BatchGetUserResp{Users: result}, nil
}
```

#### 批量创建（部分成功模式）

```go
func (l *BatchCreateUserLogic) BatchCreateUser(in *core.BatchCreateUserReq) (*core.BatchCreateUserResp, error) {
    if len(in.Users) > 50 {
        return nil, errorx.NewRequestParamError("单次最多创建 50 条")
    }
    var successCount int64
    var errors []*core.BatchError
    for i, user := range in.Users {
        if _, err := l.createSingleUser(user); err != nil {
            errors = append(errors, &core.BatchError{Index: int64(i), Message: err.Error()})
        } else {
            successCount++
        }
    }
    return &core.BatchCreateUserResp{
        SuccessCount: successCount,
        FailedCount:  int64(len(errors)),
        Errors:       errors,
    }, nil
}
```

#### 批量更新（事务模式，全成功或全失败）

```go
func (l *BatchUpdateStatusLogic) BatchUpdateStatus(in *core.BatchUpdateStatusReq) (*core.Empty, error) {
    err := l.svcCtx.DB.TransactCtx(l.ctx, func(ctx context.Context, session sqlx.Session) error {
        for _, id := range in.Ids {
            result, err := session.ExecCtx(ctx, "UPDATE users SET status = ? WHERE id = ?", in.Status, id)
            if err != nil {
                return err
            }
            rows, _ := result.RowsAffected()
            if rows == 0 {
                return errors.Errorf("用户 %d 不存在", id)
            }
        }
        return nil
    })
    return &core.Empty{}, err
}
```

---

### 分页设计

#### Offset 分页（适合后台列表，数据量可控）

```go
func (l *ListUserLogic) ListUser(in *core.ListUserReq) (*core.ListUserResp, error) {
    page := in.Page
    if page < 1 { page = 1 }
    pageSize := in.PageSize
    if pageSize < 1 || pageSize > 100 { pageSize = 20 }

    list, total, err := l.svcCtx.UserModel.FindList(l.ctx, page, pageSize, whereBuilder)
    if err != nil {
        return nil, err
    }
    return &core.ListUserResp{List: list, Total: total}, nil
}
```

#### 游标分页（适合无限滚动，大数据量）

```go
func (l *ListOrderLogic) ListOrder(in *core.ListOrderReq) (*core.ListOrderResp, error) {
    limit := in.PageSize + 1 // 多查一条判断是否有更多
    list, err := l.svcCtx.OrderModel.FindAfterCursor(l.ctx, in.Cursor, limit)
    if err != nil {
        return nil, err
    }
    hasMore := int64(len(list)) > in.PageSize
    if hasMore {
        list = list[:in.PageSize]
    }
    var nextCursor int64
    if len(list) > 0 {
        nextCursor = list[len(list)-1].Id
    }
    return &core.ListOrderResp{List: convertToOrderInfo(list), NextCursor: nextCursor, HasMore: hasMore}, nil
}
```

#### 分页选择指南

| 场景 | 推荐方式 |
|------|----------|
| 后台管理列表 | Offset（需要跳页，数据量可控） |
| 移动端无限滚动 | 游标（性能好，用户体验好） |
| 时间线/日志 | 时间范围 + 游标（按时间分区） |
| 搜索结果 | Offset（限制最大页数 ≤ 1000 条） |

---

### 幂等接口设计

#### 创建接口幂等（RequestId）

```go
func (l *CreateOrderLogic) CreateOrder(in *core.CreateOrderReq) (*core.CreateOrderResp, error) {
    // 1. 幂等检查
    existing, err := l.svcCtx.OrderModel.FindByRequestId(l.ctx, in.RequestId)
    if err == nil && existing != nil {
        return &core.CreateOrderResp{Success: true, OrderId: existing.Id}, nil
    }
    // 2. 创建（request_id 有唯一索引）
    result, err := l.svcCtx.OrderModel.Insert(l.ctx, &model.Order{RequestId: in.RequestId, UserId: in.UserId})
    if err != nil {
        if isDuplicateKeyError(err) {
            existing, _ := l.svcCtx.OrderModel.FindByRequestId(l.ctx, in.RequestId)
            if existing != nil {
                return &core.CreateOrderResp{Success: true, OrderId: existing.Id}, nil
            }
        }
        return nil, err
    }
    orderId, _ := result.LastInsertId()
    return &core.CreateOrderResp{Success: true, OrderId: orderId}, nil
}
```

#### 状态变更幂等（乐观锁）

```go
func (l *PayOrderLogic) PayOrder(in *core.PayOrderReq) (*core.Empty, error) {
    order, err := l.svcCtx.OrderModel.FindOne(l.ctx, in.OrderId)
    if err != nil {
        return nil, err
    }
    if order.Status == OrderStatusPaid {
        return &core.Empty{}, nil // 已是目标状态，幂等返回
    }
    if order.Status != OrderStatusPending {
        return nil, errorx.NewBizError("订单状态不允许支付")
    }
    result, err := l.svcCtx.DB.ExecCtx(l.ctx,
        "UPDATE orders SET status = ?, paid_at = NOW() WHERE id = ? AND status = ?",
        OrderStatusPaid, in.OrderId, OrderStatusPending)
    if err != nil {
        return nil, err
    }
    rows, _ := result.RowsAffected()
    if rows == 0 {
        return nil, errorx.NewBizError("订单状态已变更")
    }
    return &core.Empty{}, nil
}
```

#### 场景选择指南

| 场景 | 推荐模式 |
|------|----------|
| 批量获取关联数据 | 批量 Get + Map 返回 |
| 批量导入数据 | 部分成功模式 |
| 批量状态变更 | 事务模式（全成功或全失败） |
| 后台列表页 | Offset 分页 |
| 移动端无限滚动 | 游标分页 |
| 创建类接口 | RequestId 幂等 |
| 状态变更接口 | 状态机 + 乐观锁 |

---

## 数据范围过滤

### 基于角色过滤

```go
func (m *UserManager) FindListWithDataScope(req *ListReq, currentUserId int64) ([]*model.User, int64, error) {
    currentUser, err := m.svcCtx.UserModel.FindOne(m.ctx, currentUserId)
    if err != nil {
        return nil, 0, err
    }

    whereBuilder := squirrel.And{squirrel.Eq{"deleted_at": nil}}

    // 不要硬编码 RoleId，统一通过角色配置解析数据范围
    scope, err := m.svcCtx.RoleModel.GetDataScopeByUser(m.ctx, currentUserId)
    if err != nil {
        return nil, 0, err
    }

    switch scope {
    case "all":
        // 超级管理员：查看所有
    case "department":
        whereBuilder = append(whereBuilder, squirrel.Eq{"department_id": currentUser.DepartmentId})
    default:
        // 仅本人
        whereBuilder = append(whereBuilder, squirrel.Eq{"id": currentUserId})
    }

    if req.Status > 0 {
        whereBuilder = append(whereBuilder, squirrel.Eq{"status": req.Status})
    }

    return m.svcCtx.UserModel.FindList(m.ctx, req.Page, req.PageSize, whereBuilder)
}
```
