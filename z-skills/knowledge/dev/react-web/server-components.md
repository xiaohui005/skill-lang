# Server vs Client 组件规则

## 核心概念

Next.js 14 App Router 中，**所有组件默认是 Server Component**——在服务器上渲染，不发送 JavaScript 到浏览器。这让页面更快、Bundle 更小。

只有加了 `'use client'` 指令的组件才会在浏览器运行。

## 什么时候必须用 Client Component

| 需要这个功能 | 原因 |
|-------------|------|
| `useState`, `useReducer` | 服务端没有状态的概念 |
| `useEffect`, `useLayoutEffect` | 服务端没有生命周期 |
| `onClick`, `onChange` 等事件 | 服务端无法监听用户操作 |
| `useRef` 操作 DOM | 服务端没有 DOM |
| `localStorage`, `sessionStorage` | 浏览器专属 API |
| `navigator`, `window`, `document` | 浏览器专属 API |
| 第三方仅客户端库（地图、编辑器） | 这些库本身要求浏览器环境 |

## 最小化 Client 边界

**关键原则：** `'use client'` 标记的是边界，从这个组件起（包括它所有的子组件）都会变成 Client Component。所以要把这个边界推到尽可能深的地方。

### 错误示例 ❌

```tsx
// app/products/[id]/page.tsx
'use client'; // 整个页面都成了 Client Component！
import { useState } from 'react';

export default function ProductPage({ params }) {
  const [quantity, setQuantity] = useState(1);
  // ...大量数据获取逻辑
}
```

问题：整个页面无法在服务端渲染，失去 SSR/SSG 优势，JS Bundle 变大。

### 正确示例 ✅

```tsx
// app/products/[id]/page.tsx（Server Component）
import { getProduct } from '@/services/productService';
import ProductInfo from './ProductInfo';
import QuantitySelector from './QuantitySelector'; // Client Component

export default async function ProductPage({ params }) {
  const product = await getProduct(params.id); // 服务端直接获取，无需 API 路由
  return (
    <div>
      <ProductInfo product={product} />    {/* Server Component，纯展示 */}
      <QuantitySelector />                  {/* Client Component，有交互 */}
    </div>
  );
}

// components/QuantitySelector.tsx
'use client'; // 只有这个小组件是 Client
import { useState } from 'react';

export default function QuantitySelector() {
  const [qty, setQty] = useState(1);
  return (
    <div>
      <button onClick={() => setQty(q => q - 1)}>-</button>
      <span>{qty}</span>
      <button onClick={() => setQty(q => q + 1)}>+</button>
    </div>
  );
}
```

## 传递数据给 Client Component

Server Component 可以把数据通过 props 传给 Client Component：

```tsx
// Server Component 获取数据，传给 Client
export default async function Page() {
  const user = await getCurrentUser();
  return <UserAvatar user={user} />; // Client Component 接收 props
}

// Client Component
'use client';
export function UserAvatar({ user }: { user: User }) {
  const [showMenu, setShowMenu] = useState(false);
  return (
    <div onClick={() => setShowMenu(true)}>
      <img src={user.avatar} alt={user.name} />
    </div>
  );
}
```

**限制：** 只能传递可序列化的数据（字符串、数字、数组、普通对象）。不能传函数（Server Action 除外）或类实例。

## Server Component 的能力

Server Component 可以做 Client Component 做不到的事：

```tsx
// 直接访问数据库（不经过 API 路由）
import { db } from '@/lib/db';

export default async function UserList() {
  const users = await db.user.findMany(); // 直接查询！
  return <ul>{users.map(u => <li key={u.id}>{u.name}</li>)}</ul>;
}

// 直接读取环境变量（不暴露给客户端）
export default async function Config() {
  const apiKey = process.env.INTERNAL_API_KEY; // 安全，不发送到浏览器
  const data = await fetch('...', { headers: { 'x-api-key': apiKey } });
  return <div>{data.result}</div>;
}
```

## 常见错误对照表

| 错误 | 正确做法 |
|------|----------|
| Server Component 里用 `useState` | 抽出一个 Client Component 来管理状态 |
| Server Component 里绑定 `onClick` | 抽出 Client Component 处理点击 |
| Client Component 直接查数据库 | 改为 Server Component，或通过 API Route / Server Action |
| Client Component 用 `process.env.SECRET` | 改为 Server Component 读取，通过 props 传递非敏感部分 |
| `'use client'` 组件 import 了 Server-only 模块 | 将数据获取移到 Server Component，通过 props 传入 |
| 忘记 Suspense 边界导致页面卡住 | 用 `<Suspense fallback={<Loading />}>` 包裹异步 Server Component |

## Suspense 和 loading.tsx

异步 Server Component（有 await 的）需要 Suspense 边界：

```tsx
// 方式一：loading.tsx（路由级别，整个页面的加载态）
// app/products/loading.tsx
export default function Loading() {
  return <ProductSkeleton />;
}

// 方式二：Suspense（组件级别，精细控制）
import { Suspense } from 'react';

export default function Page() {
  return (
    <div>
      <Header />  {/* 立即显示 */}
      <Suspense fallback={<ProductSkeleton />}>
        <ProductList />  {/* 等这个 async 组件加载 */}
      </Suspense>
    </div>
  );
}
```
