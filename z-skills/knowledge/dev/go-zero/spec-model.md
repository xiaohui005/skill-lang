# Go-Zero Model 规范

> 表结构设计（字段类型、命名、索引、DDL）→ 见独立数据库知识库 `../mysql/` 或 `../postgres/`。本文档聚焦 Go 代码层面的 Model 使用规范（goctl model 工具链 / sql.Null / 富方法 / 缓存集成）。

## 文件组织

```
model/
├── usermodel.go          # 接口定义 + 自定义方法（可修改）
├── usermodel_gen.go      # 自动生成实现（不可修改）
├── vars.go               # 全局变量（自动生成）
└── types.go              # 通用类型定义（可修改）
```

> goctl 命令见 SKILL.md 的「goctl 命令速查」。

---

## Model 结构

自动生成部分（`*model_gen.go`）不可修改，自定义方法写在 `*model.go`。可空字段用 `sql.NullString`/`sql.NullTime`，辅助函数在 `model/types.go`。

```go
// *model.go 中添加自定义方法
func (m *customUserModel) FindByPhone(ctx context.Context, phone string) (*User, error) {
    // ...
}
```

---

## 自定义查询方法

### Squirrel 条件构建

```go
// RowBuilder 定义（自动生成）
func (m *defaultUserModel) RowBuilder() squirrel.SelectBuilder {
    return squirrel.Select(userRows).From(m.table)
}

// 项目约定：使用 whereBuilder 组装条件
whereBuilder := squirrel.And{
    squirrel.Eq{"deleted_at": nil},
}
if status > 0 {
    whereBuilder = append(whereBuilder, squirrel.Eq{"status": status})
}
if keyword != "" {
    whereBuilder = append(whereBuilder, squirrel.Or{
        squirrel.Like{"name": "%" + keyword + "%"},
        squirrel.Like{"phone": "%" + keyword + "%"},
    })
}

builder := m.RowBuilder().Where(whereBuilder).OrderBy("created_at DESC")
```

### FindOneByQuery

```go
func (m *customUserModel) FindByPhone(ctx context.Context, phone string) (*User, error) {
    builder := m.RowBuilder().
        Where(squirrel.Eq{"phone": phone}).
        Where("deleted_at IS NULL").
        Limit(1)

    query, args, err := builder.ToSql()
    if err != nil {
        return nil, err
    }

    var user User
    err = m.QueryRowNoCacheCtx(ctx, &user, query, args...)
    switch err {
    case nil:
        return &user, nil
    case sqlc.ErrNotFound:
        return nil, ErrNotFound
    default:
        return nil, err
    }
}
```

### FindAll

```go
func (m *customUserModel) FindByStatus(ctx context.Context, status int64) ([]*User, error) {
    builder := m.RowBuilder().
        Where(squirrel.Eq{"status": status}).
        Where("deleted_at IS NULL")

    query, args, err := builder.ToSql()
    if err != nil {
        return nil, err
    }

    var users []*User
    err = m.QueryRowsNoCacheCtx(ctx, &users, query, args...)
    return users, err
}
```

### 多条件动态查询

```go
func (m *customUserModel) Search(ctx context.Context, req *SearchReq) ([]*User, int64, error) {
    whereBuilder := squirrel.And{squirrel.Eq{"deleted_at": nil}}

    if req.Status > 0 {
        whereBuilder = append(whereBuilder, squirrel.Eq{"status": req.Status})
    }
    if req.Keyword != "" {
        whereBuilder = append(whereBuilder, squirrel.Or{
            squirrel.Like{"name": "%" + req.Keyword + "%"},
            squirrel.Like{"phone": "%" + req.Keyword + "%"},
        })
    }
    if req.StartDate != "" {
        whereBuilder = append(whereBuilder, squirrel.GtOrEq{"created_at": req.StartDate})
    }

    // 查询总数
    countQuery, countArgs, _ := squirrel.Select("COUNT(*)").From(m.table).Where(whereBuilder).ToSql()
    var total int64
    m.QueryRowNoCacheCtx(ctx, &total, countQuery, countArgs...)

    // 查询列表
    offset := (req.Page - 1) * req.PageSize
    listBuilder := m.RowBuilder().
        Where(whereBuilder).
        OrderBy("created_at DESC").
        Limit(uint64(req.PageSize)).Offset(uint64(offset))

    list, err := m.FindAll(ctx, listBuilder)
    return list, total, err
}
```

---

## 分页查询

### 标准分页

```go
func (m *customUserModel) FindList(ctx context.Context, page, pageSize int64, keyword string) ([]*User, int64, error) {
    whereBuilder := squirrel.And{
        squirrel.Eq{"deleted_at": nil},
    }

    if keyword != "" {
        whereBuilder = append(whereBuilder, squirrel.Or{
            squirrel.Like{"name": "%" + keyword + "%"},
            squirrel.Like{"phone": "%" + keyword + "%"},
        })
    }

    // 查询总数
    countBuilder := squirrel.Select("COUNT(*)").From(m.table).Where(whereBuilder)
    countQuery, countArgs, _ := countBuilder.ToSql()

    var total int64
    m.QueryRowNoCacheCtx(ctx, &total, countQuery, countArgs...)

    // 查询列表
    offset := (page - 1) * pageSize
    listBuilder := m.RowBuilder().
        Where(whereBuilder).
        OrderBy("created_at DESC").
        Limit(uint64(pageSize)).Offset(uint64(offset))

    list, err := m.FindAll(ctx, listBuilder)
    return list, total, err
}
```

### 游标分页（大数据量）

```go
func (m *customUserModel) FindListByCursor(ctx context.Context, lastId, pageSize int64) ([]*User, error) {
    builder := m.RowBuilder().
        Where(squirrel.Gt{"id": lastId}).
        Where("deleted_at IS NULL").
        OrderBy("id ASC").
        Limit(uint64(pageSize))

    return m.FindAll(ctx, builder)
}
```

---

## 批量操作

### BatchInsert

```go
func (m *customUserModel) BatchInsert(ctx context.Context, users []*User) error {
    if len(users) == 0 {
        return nil
    }

    builder := squirrel.Insert(m.table).
        Columns("name", "phone", "email", "status")

    for _, user := range users {
        builder = builder.Values(user.Name, user.Phone, user.Email, user.Status)
    }

    query, args, err := builder.ToSql()
    if err != nil {
        return err
    }

    _, err = m.ExecNoCacheCtx(ctx, query, args...)
    return err
}
```

### BatchUpdate

```go
func (m *customUserModel) BatchUpdateStatus(ctx context.Context, ids []int64, status int64) error {
    if len(ids) == 0 {
        return nil
    }

    builder := squirrel.Update(m.table).
        Set("status", status).
        Set("updated_at", time.Now()).
        Where(squirrel.Eq{"id": ids})

    query, args, err := builder.ToSql()
    if err != nil {
        return err
    }

    _, err = m.ExecNoCacheCtx(ctx, query, args...)
    return err
}
```

### FindByIds

```go
func (m *customUserModel) FindByIds(ctx context.Context, ids []int64) ([]*User, error) {
    if len(ids) == 0 {
        return []*User{}, nil
    }

    builder := m.RowBuilder().
        Where(squirrel.Eq{"id": ids}).
        Where("deleted_at IS NULL")

    return m.FindAll(ctx, builder)
}

// 返回 Map（便于查找）
func (m *customUserModel) FindMapByIds(ctx context.Context, ids []int64) (map[int64]*User, error) {
    users, err := m.FindByIds(ctx, ids)
    if err != nil {
        return nil, err
    }

    userMap := make(map[int64]*User, len(users))
    for _, user := range users {
        userMap[user.Id] = user
    }
    return userMap, nil
}
```

---

## 缓存配置

### 缓存行为

```go
// FindOne 自动使用缓存（goctl 生成时加 -c 启用）
user, err := m.FindOne(ctx, userId)
// 1. 先查 Redis: cache:users:id:123
// 2. 未命中则查 MySQL
// 3. 查到后写入 Redis

// Update/Delete 自动删除缓存
```

### 自定义缓存钩子

goctl 自定义模板会在 `*_gen.go` 中生成三个缓存钩子方法，在 `*_model.go` 中实现。当 Insert/Update/Delete 操作需要额外清理缓存时使用：

```go
// *_model.go 中实现（默认返回 nil，按需覆盖）
func (m *customXxxModel) getExtraCacheKeysForInsert(data *Xxx) []string {
    // 插入时需要额外清理的缓存 key
    // 例：清理按 phone 查询的缓存
    return []string{fmt.Sprintf("cache:xxx:phone:%s", data.Phone)}
}

func (m *customXxxModel) getExtraCacheKeysForUpdate(data *Xxx) []string {
    // 更新时需要额外清理的缓存 key
    return nil
}

func (m *customXxxModel) getExtraCacheKeysForDelete(id uint64) []string {
    // 删除时需要额外清理的缓存 key
    return nil
}
```

**使用场景**：当 Model 有自定义缓存查询（如 `FindByPhone` 使用了 `QueryRowCtx` 带缓存 key），在数据变更时需要通过钩子清理对应缓存，否则会出现缓存不一致。

### 自定义缓存查询

```go
func (m *customUserModel) FindByPhone(ctx context.Context, phone string) (*User, error) {
    cacheKey := fmt.Sprintf("cache:users:phone:%s", phone)

    var user User
    err := m.QueryRowCtx(ctx, &user, cacheKey, func(ctx context.Context, conn sqlx.SqlConn, v interface{}) error {
        query := fmt.Sprintf("SELECT %s FROM %s WHERE phone = ? AND deleted_at IS NULL LIMIT 1",
            userRows, m.table)
        return conn.QueryRowCtx(ctx, v, query, phone)
    })

    switch err {
    case nil:
        return &user, nil
    case sqlc.ErrNotFound:
        return nil, ErrNotFound
    default:
        return nil, err
    }
}
```

---

## 软删除

### 项目约定

- `deleted_at` 字段类型 `DATETIME NULL`，需加索引 `INDEX idx_deleted_at (deleted_at)`
- 所有查询必须加 `WHERE deleted_at IS NULL` 条件
- 唯一索引需包含 `deleted_at` 以避免冲突：`CREATE UNIQUE INDEX uk_phone_deleted ON users(phone, deleted_at)`

### Model 实现

```go
// 软删除
func (m *customUserModel) SoftDelete(ctx context.Context, id int64) error {
    builder := squirrel.Update(m.table).
        Set("deleted_at", time.Now()).
        Where(squirrel.Eq{"id": id}).
        Where("deleted_at IS NULL")

    query, args, _ := builder.ToSql()
    _, err := m.ExecNoCacheCtx(ctx, query, args...)
    return err
}

// 批量软删除
func (m *customUserModel) BatchSoftDelete(ctx context.Context, ids []int64) error {
    builder := squirrel.Update(m.table).
        Set("deleted_at", time.Now()).
        Where(squirrel.Eq{"id": ids}).
        Where("deleted_at IS NULL")

    query, args, _ := builder.ToSql()
    _, err := m.ExecNoCacheCtx(ctx, query, args...)
    return err
}
```

---

## 事务处理

事务通常在 Manager 层使用，用于跨 Model 的写入协调。

```go
func (l *CreateOrderLogic) CreateOrder(req *CreateOrderReq) error {
    return l.svcCtx.DB.TransactCtx(l.ctx, func(ctx context.Context, session sqlx.Session) error {
        // 1. 扣减库存
        _, err := session.ExecCtx(ctx,
            "UPDATE products SET stock = stock - ? WHERE id = ? AND stock >= ?",
            req.Quantity, req.ProductId, req.Quantity)
        if err != nil {
            return err
        }

        // 2. 创建订单
        _, err = session.ExecCtx(ctx,
            "INSERT INTO orders (user_id, product_id, quantity) VALUES (?, ?, ?)",
            req.UserId, req.ProductId, req.Quantity)
        return err
    })
}
```

