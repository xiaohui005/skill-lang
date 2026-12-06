# 权限控制指南

## 三层权限体系

| 层级 | 实现位置 | 控制粒度 |
|------|----------|----------|
| 路由级 | `config/routes.ts` 的 `access` 字段 | 整个页面不可访问（显示 403） |
| 组件级 | `useAccess()` + `<Access>` 组件 | 按钮、操作项不可见/不可用 |
| 数据级 | 后端 API 控制 | 数据可见范围（前端不负责） |

---

## 1. 定义权限（src/access.ts）

```typescript
// src/access.ts
export default function access(initialState: { currentUser?: API.CurrentUser }) {
  const { currentUser } = initialState || {};
  const permissions = currentUser?.permissions || [];
  const role = currentUser?.role;

  return {
    // 角色判断
    isAdmin: role === 'admin',
    isOperator: role === 'operator' || role === 'admin',

    // 资源权限（推荐格式：can + 动词 + 资源名）
    canViewUser: permissions.includes('view.user'),
    canCreateUser: permissions.includes('create.user'),
    canEditUser: permissions.includes('edit.user'),
    canDeleteUser: permissions.includes('delete.user'),

    canViewOrder: permissions.includes('view.order'),
    canEditOrder: permissions.includes('edit.order'),
  };
}
```

**命名规范：**
- 路由访问权限：`canView{Resource}`（如 `canViewUser`）
- 操作权限：`can{Action}{Resource}`（如 `canCreateUser`, `canDeleteOrder`）

---

## 2. 路由配置权限（config/routes.ts）

```typescript
// config/routes.ts
export default [
  {
    path: '/user',
    name: '用户管理',
    icon: 'user',
    access: 'canViewUser',       // 引用 access.ts 中的键名
    routes: [
      {
        path: '/user/list',
        name: '用户列表',
        component: './User',
      },
      {
        path: '/user/:id',
        name: '用户详情',
        component: './User/Detail',
        hideInMenu: true,          // 不显示在菜单，但路由存在
      },
    ],
  },
  {
    path: '/order',
    name: '订单管理',
    icon: 'shopping',
    access: 'canViewOrder',
    component: './Order',
  },
];
```

**规则：**
- `access` 字段值必须与 `src/access.ts` 返回对象的键名完全一致
- 无 `access` 字段的路由对所有登录用户可见
- `hideInMenu: true` 隐藏菜单项但保留路由（用于详情页）
- 无权限时自动显示框架内置的 403 页面

---

## 3. 组件级权限控制

### useAccess Hook

```typescript
import { useAccess } from '@umijs/max';

const UserList: React.FC = () => {
  const access = useAccess();

  return (
    <ProTable
      toolBarRender={() => [
        // 只有有创建权限的用户才能看到新建按钮
        access.canCreateUser && (
          <Button key="create" type="primary" onClick={handleCreate}>
            新建用户
          </Button>
        ),
      ]}
      columns={[
        // ...其他列
        {
          title: '操作',
          valueType: 'option',
          render: (_, record) => [
            access.canEditUser && (
              <a key="edit" onClick={() => handleEdit(record)}>编辑</a>
            ),
            access.canDeleteUser && (
              <Popconfirm key="delete" title="确认删除？" onConfirm={() => handleDelete(record.id)}>
                <a style={{ color: 'red' }}>删除</a>
              </Popconfirm>
            ),
          ].filter(Boolean),
        },
      ]}
    />
  );
};
```

### Access 组件（声明式）

```typescript
import { Access, useAccess } from '@umijs/max';

const { canEditUser } = useAccess();

// 无权限时显示 fallback
<Access
  accessible={canEditUser}
  fallback={<span style={{ color: '#ccc' }}>无权限</span>}
>
  <Button type="primary">编辑</Button>
</Access>

// 无权限时隐藏（不渲染）
<Access accessible={canEditUser}>
  <Button>编辑</Button>
</Access>
```

### 编程式判断

```typescript
const access = useAccess();

// 在事件处理中判断
const handleSensitiveAction = () => {
  if (!access.isAdmin) {
    message.warning('需要管理员权限');
    return;
  }
  // 执行操作
};
```

---

## 4. 新增权限的完整流程

1. **后端**：在权限列表中新增权限字符串（如 `view.report`）
2. **access.ts**：新增对应的权限判断

```typescript
canViewReport: permissions.includes('view.report'),
```

3. **routes.ts**：新路由加 `access` 字段

```typescript
{
  path: '/report',
  name: '报表',
  access: 'canViewReport',
  component: './Report',
}
```

4. **页面组件**：需要操作按钮权限时用 `useAccess()`

---

## 5. 常见问题

### Q: 路由配了 access 但 403 页面不对？

检查 `src/access.ts` 的函数返回值中是否有对应的键，且拼写完全一致。

### Q: 按钮权限如何在 ProTable 的 columns 中处理？

由于 `columns` 是在组件函数体内定义的，可以直接用 `access` 变量：

```typescript
const access = useAccess();

const columns: ProColumns<API.UserItem>[] = [
  // ...
  {
    title: '操作',
    valueType: 'option',
    render: (_, record) => [
      access.canEditUser && <a key="edit">编辑</a>,
      access.canDeleteUser && <a key="delete">删除</a>,
    ].filter(Boolean),
  },
];
```

### Q: 权限数据从哪里来？

来自 `src/app.tsx` 中 `getInitialState` 函数加载的用户信息。`access.ts` 接收 `initialState` 作为参数，通常包含 `currentUser` 对象。

---

## 反面例子：访问被拒不要删 access 检查

**场景**：调试时点击页面菜单 access 不通过 → AI 倾向直接删除 `access:` prop 来"跑通"。

**错误处理**（生产环境留下越权访问漏洞）：

```typescript
❌ // config/routes.ts
{
  path: '/users/subject-auth',
  component: './users/SubjectAuth',
  // access: 'menu:user:subject-auth',  ← 删掉了
}
```

**根因**：access 不通过的真正原因是 `access.ts` 没定义对应权限 key，或者当前管理员角色没有该权限。删 access prop 让所有用户都能访问，把开发期"调试不便"转嫁成生产期"越权漏洞"。

**正确处理**（保留 access + 补全权限定义 + 配置角色权限）：

```typescript
✅ // config/routes.ts 不动
{
  path: '/users/subject-auth',
  component: './users/SubjectAuth',
  access: 'menu:user:subject-auth',
}

// access.ts 加：
export default function access(initialState) {
  return {
    'menu:user:subject-auth': initialState?.permissions?.includes('menu:user:subject-auth'),
    // ... 其他权限
  };
}

// 然后通过 rbac_sync 或后台给当前管理员角色加这条权限
```

**通用原则**：访问被拒 → 补全权限定义，不删 access。类似规则也适用于 `<Access>` 组件、`useAccess()` hook 调用——都不能擅自移除。


---

## 反例：未读临近注释判断错权限

管"不擅自移除"，反向约束"不擅自补加"。

### 反例：/dashboard 误判要加 access

**AI 错误判断**：检查发现 `routes.ts` 中 `/dashboard` 没有 access 字段，建议补充权限门控。

**实际产品决策**：`routes.ts:23` 上方明确注释：

```typescript
// 首页：数据看板（不加 access，保证任何登录态账户都有入口）
{ path: '/dashboard', component: '@/pages/Dashboard', name: '数据看板' },
```

这是**产品有意为之的开放路径** — 任何登录态账户都该能进首页，加 access 反而违反产品决策。

**预防**：改 access 前先 `grep` 临近注释，关键词：
- `// 首页` / `// 默认` / `// 产品决策` / `// 不加 access`
- `// 任何` / `// 登录态` / `// 公开` / `// 开放`

### 决策树（access 改动前）

```
发现某路由没 access 字段
  ↓
grep 临近注释（命中行上下 ±5 行）
  ├── 命中产品决策类注释
  │   → 不动 access，复述给用户："上方注释明确不加 access 是产品决策"
  │   → 等用户明确肯定才能改（如"产品决策已变更"）
  └── 没命中
      → 提议补 access，复述当前现状
      → 用户肯定后再改

发现某路由已配 access
  ↓
绝对不擅自删 → 应补全权限定义而非删检查
```

