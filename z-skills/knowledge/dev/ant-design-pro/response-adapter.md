# 响应格式适配指南

## 后端响应格式

后端使用 `responsex.HttpResponse` 统一包裹所有响应：

```typescript
// 成功（单条数据）
{ success: true, data: { id: 1, name: "张三" } }

// 成功（列表）
{ success: true, data: { list: [...], total: 100 } }

// 业务失败
{ success: false, message: "用户不存在", type: "warning" }

// 系统错误
{ success: false, message: "服务器内部错误", type: "error" }
```

---

## app.tsx 拦截器解包

`src/app.tsx` 中的 `responseInterceptors` 会自动解包外层 `HttpResponse`：

```typescript
// src/app.tsx
export const request: RequestConfig = {
  responseInterceptors: [
    (response) => {
      const body = response.data as { success?: boolean; message?: string; data?: unknown };
      if (body?.success === false) {
        message.error(body?.message || '请求失败');
        return Promise.reject(body);
      }
      // 解包：将 response.data 替换为内层 data
      if (body?.data !== undefined) {
        response.data = body.data;
      }
      return response;
    },
  ],
};
```

**解包效果：**
- 原始响应：`{ success: true, data: { list: [...], total: 10 } }`
- 拦截后，`request<T>` 的返回值变为：`{ list: [...], total: 10 }`

---

## 关键规则：开发前必须先读 app.tsx

不同项目的拦截器实现可能不同，数据访问路径也不同。**每次接入新项目，先读 `src/app.tsx` 确认拦截器逻辑，再决定页面中的数据访问写法。**

---

## 正确的数据访问写法

### ✅ 拦截器已解包（标准情况）

```typescript
// 拦截器将 response.data 替换为 body.data
// 所以 res 直接是内层 data 对象

// 列表接口
const res = await listUser(params);
// res = { list: [...], total: 10 }  ← 已解包
return { data: res.list, total: res.total, success: true };

// 单条接口
const res = await getUser({ id });
// res = { id: 1, name: "张三" }  ← 已解包
setRecord(res);
```

### ❌ 错误写法（多了一层 .data）

```typescript
// ❌ 错误：res 已经是解包后的对象，res.data 是 undefined
const res = await listUser(params);
return { data: res.data.list, total: res.data.total, success: true };  // 报错！

// ❌ 错误：同样的问题
const user = await getUser({ id });
setRecord(user.data);  // undefined！
```

---

## ProTable request 函数标准写法

```typescript
<ProTable<API.UserItem>
  request={async (params, sort, filter) => {
    const res = await listUser({
      ...params,
      sortField: Object.keys(sort)[0],
      sortOrder: Object.values(sort)[0],
    });
    // 拦截器已解包，res 直接是 { list, total }
    return {
      data: res.list,
      total: res.total,
      success: true,
    };
  }}
/>
```

---

## 如果项目没有拦截器（或拦截器不解包）

```typescript
// 没有拦截器时，res 是完整的响应体
const res = await listUser(params);
// res = { success: true, data: { list: [...], total: 10 } }

return {
  data: res.data.list,    // 需要 .data 层
  total: res.data.total,
  success: res.success,
};
```

**判断方式**：读 `src/app.tsx`，看 `responseInterceptors` 是否有 `response.data = body.data` 这行。有 → 已解包；无 → 未解包。

---

## 错误处理

拦截器已统一处理 `success: false` 的情况（弹出 `message.error`）。页面代码中通常只需处理网络异常：

```typescript
const handleDelete = async (id: number) => {
  try {
    await deleteUser({ id });
    message.success('删除成功');
    actionRef.current?.reload();
  } catch (error) {
    // 拦截器已处理业务错误，这里只处理网络层异常
    message.error('操作失败，请重试');
  }
};
```
